import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/calculation.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get currentUserId {
    return _auth.currentUser?.uid;
  }

  Future<void> saveUserProfile({
    required String name,
    required String email,
  }) async {
    final uid = currentUserId;

    print('Firestore: Saving user profile...');
    print('Firestore: Current UID = $uid');

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    try {
      await _db.collection('users').doc(uid).set({
        'name': name,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('Firestore: User profile saved successfully!');
    } catch (e) {
      print('Firestore ERROR: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getUserProfile() async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final doc = await _db.collection('users').doc(uid).get();

    if (!doc.exists) {
      return null;
    }

    return doc.data();
  }

  Future<void> saveTdeeProfile({
    required int age,
    required String gender,
    required double heightCm,
    required double weightKg,
    required String diabetesType,
    required String activityLevel,
    required String healthInformation,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    await _db.collection('users').doc(uid).set({
      'age': age,
      'gender': gender,
      'height': heightCm,
      'weight': weightKg,
      'diabetesType': diabetesType,
      'activityLevel': activityLevel,
      'healthInformation': healthInformation,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveCalculationHistory(
    TdeeCalculationResult result,
  ) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    await _db
        .collection('users')
        .doc(uid)
        .collection('calculation_history')
        .add({
      'bmr': result.bmr,
      'tdee': result.tdee,
      'bmi': result.bmi,
      'carbs': result.carbs,
      'protein': result.protein,
      'fat': result.fat,
      'calculatedAt': FieldValue.serverTimestamp(),
    });
  }
  
  // Save TDEE calculation for the selected date
  Future<void> saveDailyCalculation(
    TdeeCalculationResult result, {
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    await _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .set({
      'bmr': result.bmr,
      'tdee': result.tdee,
      'bmi': result.bmi,
      'carbs': result.carbs,
      'protein': result.protein,
      'fat': result.fat,
      'calculatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }  

  // Get today's TDEE calculation
  Future<TdeeCalculationResult?> getTodayDailyCalculation({DateTime? date}) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
    '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    final doc = await _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    final data = doc.data()!;

    if (data['tdee'] == null) {
      return null;
    }

    return TdeeCalculationResult(
      bmr: (data['bmr'] as num).toDouble(),
      tdee: (data['tdee'] as num).toDouble(),
      bmi: (data['bmi'] as num).toDouble(),
      carbs: (data['carbs'] as num).toDouble(),
      protein: (data['protein'] as num).toDouble(),
      fat: (data['fat'] as num).toDouble(),
    );
  }

  Future<TdeeCalculationResult?> getLatestCalculationHistory() async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final snapshot = await _db
        .collection('users')
        .doc(uid)
        .collection('calculation_history')
        .orderBy('calculatedAt', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      return null;
    }

    final data = snapshot.docs.first.data();

    return TdeeCalculationResult(
      bmr: (data['bmr'] as num).toDouble(),
      tdee: (data['tdee'] as num).toDouble(),
      bmi: (data['bmi'] as num).toDouble(),
      carbs: (data['carbs'] as num).toDouble(),
      protein: (data['protein'] as num).toDouble(),
      fat: (data['fat'] as num).toDouble(),
    );
  }

  // Save food to daily tracking
  Future<void> addFoodToDailyTracking({
    required String foodName,
    required String mealType,
    required double calories,
    required double carbs,
    required double protein,
    required double fat,
    required double servingSize,
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    // Get today's date
    final selectedDate = date ?? DateTime.now();

    final dateId =
      '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    await _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .collection('foods')
        .add({
      'foodName': foodName,
      'mealType': mealType,
      'calories': calories,
      'carbs': carbs,
      'protein': protein,
      'fat': fat,
      'servingSize': servingSize,
      'addedAt': FieldValue.serverTimestamp(),
    });
  }

  // Get today's food tracking records
  Future<List<Map<String, dynamic>>> getDailyFoodTracking({DateTime? date}) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
      '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    final snapshot = await _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .collection('foods')
        .orderBy('addedAt', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      return {
        'id': doc.id,
        ...doc.data(),
      };
    }).toList();
  }

  // Remove food from daily tracking
  Future<void> removeFoodFromDailyTracking({
    required String foodId,
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
      '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    await _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .collection('foods')
        .doc(foodId)
        .delete();
  }

  // Calculate today's nutrition summary
  Future<Map<String, double>> getDailyNutritionSummary() async {
    final foods = await getDailyFoodTracking();

    double totalCalories = 0;
    double totalCarbs = 0;
    double totalProtein = 0;
    double totalFat = 0;

    for (final food in foods) {
      totalCalories += (food['calories'] as num).toDouble();
      totalCarbs += (food['carbs'] as num).toDouble();
      totalProtein += (food['protein'] as num).toDouble();
      totalFat += (food['fat'] as num).toDouble();
    }

    return {
      'calories': totalCalories,
      'carbs': totalCarbs,
      'protein': totalProtein,
      'fat': totalFat,
    };
  }

  // Update serving quantity in daily tracking
  Future<void> updateFoodServing({
    required String trackingId,
    required String foodName,
    required String mealType,
    required String recommendationType,
    required double servingSize,
    required double caloriesPerServing,
    required double carbsPerServing,
    required double proteinPerServing,
    required double fatPerServing,
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
      '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    final foodRef = _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .collection('foods')
        .doc(trackingId);

    if (servingSize <= 0) {
      await foodRef.delete();
      return;
    }

    await foodRef.set({
      'foodName': foodName,
      'mealType': mealType,
      'recommendationType': recommendationType,
      'servingSize': servingSize,
      'calories': caloriesPerServing * servingSize,
      'carbs': carbsPerServing * servingSize,
      'protein': proteinPerServing * servingSize,
      'fat': fatPerServing * servingSize,
      'addedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Update serving quantity for legacy food tracking
  Future<void> updateLegacyFoodServing({
    required String trackingId,
    required double servingSize,
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    final foodRef = _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .collection('foods')
        .doc(trackingId);

    final foodDoc = await foodRef.get();

    if (!foodDoc.exists || foodDoc.data() == null) {
      throw Exception('Food tracking record not found.');
    }

    if (servingSize <= 0) {
      await foodRef.delete();
      return;
    }

    final data = foodDoc.data()!;

    final oldServing =
        (data['servingSize'] as num?)?.toDouble() ?? 0;

    if (oldServing <= 0) {
      throw Exception('Invalid original serving size.');
    }

    final calories =
        (data['calories'] as num? ?? 0).toDouble();

    final carbs =
        (data['carbs'] as num? ?? 0).toDouble();

    final protein =
        (data['protein'] as num? ?? 0).toDouble();

    final fat =
        (data['fat'] as num? ?? 0).toDouble();

    final ratio = servingSize / oldServing;

    await foodRef.update({
      'servingSize': servingSize,
      'calories': calories * ratio,
      'carbs': carbs * ratio,
      'protein': protein * ratio,
      'fat': fat * ratio,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Create a new recommendation set for each TDEE calculation
  Future<String> createRecommendationSet({
    required TdeeCalculationResult result,
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    final recommendationRef = _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .collection('recommendation_sets')
        .doc();

    await recommendationRef.set({
      'bmr': result.bmr,
      'tdee': result.tdee,
      'bmi': result.bmi,
      'carbs': result.carbs,
      'protein': result.protein,
      'fat': result.fat,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return recommendationRef.id;
  }

  // Save recommendations for a specific meal category
  Future<void> saveRecommendations({
    required String recommendationSetId,
    required String category,
    required List<dynamic> meals,
    required List<dynamic> foods,
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    await _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .collection('recommendation_sets')
        .doc(recommendationSetId)
        .collection('categories')
        .doc(category)
        .set({
      'meals': meals,
      'foods': foods,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Retrieve saved recommendations for a specific meal category
  Future<Map<String, dynamic>?> getSavedRecommendations({
    required String recommendationSetId,
    required String category,
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    final doc = await _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .collection('recommendation_sets')
        .doc(recommendationSetId)
        .collection('categories')
        .doc(category)
        .get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return doc.data();
  }

  Future<String?> getLatestRecommendationSetId({
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    final snapshot = await _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .collection('recommendation_sets')
        .orderBy('createdAt', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      return null;
    }

    return snapshot.docs.first.id;
  }

  Future<void> clearDailyRecommendationData({
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    final dailyRef = _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId);

    // Delete all recommendation sets
    final sets = await dailyRef
        .collection('recommendation_sets')
        .get();

    for (final set in sets.docs) {
      // Delete categories
      final categories = await set.reference
          .collection('categories')
          .get();

      for (final doc in categories.docs) {
        await doc.reference.delete();
      }

      // Delete tracked foods
      final foods = await set.reference
          .collection('foods')
          .get();

      for (final doc in foods.docs) {
        await doc.reference.delete();
      }

      await set.reference.delete();
    }

    // Delete legacy food tracking
    final oldFoods = await dailyRef
        .collection('foods')
        .get();

    for (final food in oldFoods.docs) {
      await food.reference.delete();
    }
  }

  //Load Food Tracking
  Future<List<Map<String, dynamic>>> getRecommendationFoodTracking({
    required String recommendationSetId,
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    final snapshot = await _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .collection('recommendation_sets')
        .doc(recommendationSetId)
        .collection('foods')
        .orderBy('addedAt', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      return {
        'id': doc.id,
        ...doc.data(),
      };
    }).toList();
  }
  
  //Update Food Quantity
  Future<void> updateRecommendationFoodServing({
    required String recommendationSetId,
    required String trackingId,
    required String foodName,
    required String mealType,
    required String recommendationType,
    required double servingSize,
    required double caloriesPerServing,
    required double carbsPerServing,
    required double proteinPerServing,
    required double fatPerServing,
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    final foodRef = _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .collection('recommendation_sets')
        .doc(recommendationSetId)
        .collection('foods')
        .doc(trackingId);

    if (servingSize <= 0) {
      await foodRef.delete();
      return;
    }

    await foodRef.set({
      'foodName': foodName,
      'mealType': mealType,
      'recommendationType': recommendationType,
      'servingSize': servingSize,
      'calories': caloriesPerServing * servingSize,
      'carbs': carbsPerServing * servingSize,
      'protein': proteinPerServing * servingSize,
      'fat': fatPerServing * servingSize,
      'addedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  //Remove Tracked Food
  Future<void> removeRecommendationFood({
    required String recommendationSetId,
    required String foodId,
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    await _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .collection('recommendation_sets')
        .doc(recommendationSetId)
        .collection('foods')
        .doc(foodId)
        .delete();
  }

  Future<List<Map<String, dynamic>>> getRecommendationSetHistory({
    DateTime? date,
  }) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final selectedDate = date ?? DateTime.now();

    final dateId =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

    final snapshot = await _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .doc(dateId)
        .collection('recommendation_sets')
        .orderBy('createdAt', descending: false)
        .get();

    return snapshot.docs.map((doc) {
      return {
        'id': doc.id,
        ...doc.data(),
      };
    }).toList();
  }

  // Get calorie intake history for Progress Page
  Future<List<Map<String, dynamic>>> getCalorieIntakeHistory() async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('User is not logged in.');
    }

    final dailySnapshot = await _db
        .collection('users')
        .doc(uid)
        .collection('daily_tracking')
        .get();

    final List<Map<String, dynamic>> history = [];

    for (final dailyDoc in dailySnapshot.docs) {
      final dateId = dailyDoc.id;
      final dailyData = dailyDoc.data();

      final recommendationSets = await dailyDoc.reference
          .collection('recommendation_sets')
          .orderBy('createdAt', descending: true)
          .get();

      double totalCalories = 0;
      String? recommendationSetId;

      Map<String, dynamic>? calculationData;

      if (recommendationSets.docs.isNotEmpty) {
        // Use the latest recommendation set
        final latestSet = recommendationSets.docs.first;
        recommendationSetId = latestSet.id;
        calculationData = latestSet.data();

        final foodsSnapshot =
            await latestSet.reference.collection('foods').get();

        for (final food in foodsSnapshot.docs) {
          totalCalories +=
              (food.data()['calories'] as num? ?? 0).toDouble();
        }
      } else {
        // Support legacy food tracking records
        calculationData = dailyData;

        final foodsSnapshot =
            await dailyDoc.reference.collection('foods').get();

        for (final food in foodsSnapshot.docs) {
          totalCalories +=
              (food.data()['calories'] as num? ?? 0).toDouble();
        }
      }

      // Include records with either TDEE calculation or tracked food
      if (calculationData['tdee'] != null ||
              totalCalories > 0) {
        history.add({
          'dateId': dateId,
          'date': DateTime.parse(dateId),
          'calories': totalCalories,
          'recommendationSetId': recommendationSetId,
          'bmr': calculationData['bmr'],
          'tdee': calculationData['tdee'],
          'bmi': calculationData['bmi'],
          'carbs': calculationData['carbs'],
          'protein': calculationData['protein'],
          'fat': calculationData['fat'],
        });
      }
    }

    history.sort((a, b) =>
        (b['date'] as DateTime).compareTo(a['date'] as DateTime));

    return history;
  }
}