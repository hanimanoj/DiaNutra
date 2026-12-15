import 'package:flutter/material.dart';
import '../../models/calculation.dart';
import '../../core/meal_distribution.dart';
import '../../services/recommendation_service.dart';
import '../../services/firestore_service.dart';
import '../../services/food_database_service.dart';

class MealRecommendationPage extends StatefulWidget {
  final TdeeCalculationResult? result;
  final DateTime selectedDate;
  final String? recommendationSetId;

  const MealRecommendationPage({
    super.key,
    required this.result,
    required this.selectedDate,
    this.recommendationSetId,
  });

  @override
  State<MealRecommendationPage> createState() =>
      _MealRecommendationPageState();
}

class _MealRecommendationPageState extends State<MealRecommendationPage> {
  final FoodDatabaseService foodDatabaseService = FoodDatabaseService();
  List<Map<String, dynamic>> foodDatabase = [];

  static const Color diaGreen = Color(0xFF176744);
  static const Color diaMint = Color(0xFFF3FFF0);
  static const Color diaCard = Color(0xFFC9DFCD);

  int selectedCategory = 0;

  String formatNutrition(dynamic value) {
    final number = value is num
        ? value.toDouble()
        : double.tryParse(value.toString()) ?? 0.0;

    return number.toStringAsFixed(1);
  }

  String? getFoodImagePath(String foodName) {
    final food = foodDatabase.firstWhere(
      (item) =>
          item['foodName'].toString().toLowerCase() ==
          foodName.toLowerCase(),
      orElse: () => {},
    );

    return food['imagePath']?.toString();
  }

  String? getMealImagePath(String dishName) {
  final name = dishName.toLowerCase();

  if (name.contains('flax seeds')) {
    return 'assets/images/OatPorridgeFlaxSeedsEggs.png';
  } else if (name.contains('chapati') || name.contains('paneer')) {
    return 'assets/images/WholeWheatChapati.png';
  } else if (name.contains('chana') || name.contains('yogurt')) {
    return 'assets/images/RoastedChana.png';
  } else if (name.contains('tofu')) {
    return 'assets/images/GrilledTofu.png';
  } else if (name.contains('egg white')) {
    return 'assets/images/BoiledEggWhites.png';
  } else if (name.contains('brown rice') || name.contains('chicken curry')) {
    return 'assets/images/BrownRice.png';
  } else if (name.contains('peanuts') || name.contains('boiled egg')) {
    return 'assets/images/RoastedPeanuts.png';
  } else if (name.contains('grilled fish')) {
    return 'assets/images/GrilledFish.png';
  }

  return null;
}

  @override
  void initState() {
    super.initState();

    loadRecommendations();
    loadDailyTracking();
    loadFoodDatabase();
  }

  final RecommendationService recommendationService = RecommendationService();
  final FirestoreService firestoreService = FirestoreService();

  List<dynamic> recommendedMeals = [];
  List<dynamic> recommendedFoods = [];

  List<Map<String, dynamic>> dailyFoods = [];

  // Generate a consistent ID for each recommendation
  String getTrackingId({
    required String foodName,
    required String mealType,
    required String recommendationType,
  }) {
    return Uri.encodeComponent(
      '$recommendationType-$mealType-$foodName',
    );
  }

  double getTrackedServing(String trackingId) {
    final existingFood = dailyFoods.where(
      (food) => food['id'] == trackingId,
    );

    if (existingFood.isEmpty) return 0;

    return (existingFood.first['servingSize'] as num).toDouble();
  }

  Map<String, double> get dailyNutritionTotals {
    double calories = 0;
    double carbs = 0;
    double protein = 0;
    double fat = 0;

    for (final food in dailyFoods) {
      calories += (food['calories'] as num? ?? 0).toDouble();
      carbs += (food['carbs'] as num? ?? 0).toDouble();
      protein += (food['protein'] as num? ?? 0).toDouble();
      fat += (food['fat'] as num? ?? 0).toDouble();
    }

    return {
      'calories': calories,
      'carbs': carbs,
      'protein': protein,
      'fat': fat,
    };
  }

  Widget _buildDonutChart({
    required double consumed,
    required double target,
    required Color color,
    required double size,
    required double strokeWidth,
    required String centerText,
  }) {
    final progress = target > 0
        ? (consumed / target).clamp(0.0, 1.0)
        : 0.0;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: 1,
              strokeWidth: strokeWidth,
              backgroundColor: Colors.transparent,
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFFE5E5E5),
              ),
            ),
          ),

          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: strokeWidth,
              strokeCap: StrokeCap.round,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                centerText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: diaGreen,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyNutritionSummary() {
    final result = widget.result;

    if (result == null) {
      return _buildPlaceholderCard(
        'Daily Nutrition Summary',
        'Please calculate your TDEE first.',
      );
    }

    final totals = dailyNutritionTotals;

    final calories = totals['calories']!;
    final carbs = totals['carbs']!;
    final protein = totals['protein']!;
    final fat = totals['fat']!;

    final calorieTarget = result.tdee;
    final carbsTarget = result.carbs;
    final proteinTarget = result.protein;
    final fatTarget = result.fat;

    String percentage(double consumed, double target) {
      if (target <= 0) return '0%';
      return '${(consumed / target * 100).round()}%';
    }

    String remaining(double consumed, double target) {
      final value = target - consumed;

      if (value >= 0) {
        return '${value.round()} kcal left';
      }

      return '${value.abs().round()} kcal over';
    }

    Widget macroItem({
      required String title,
      required double consumed,
      required double target,
      required Color color,
    }) {
      final isOver = consumed > target;

      return Row(
        children: [
          _buildDonutChart(
            consumed: consumed,
            target: target,
            color: isOver ? Colors.red : color,
            size: 38,
            strokeWidth: 5,
            centerText: percentage(consumed, target),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                Text(
                  '${consumed.round()}/${target.round()} g',
                  style: TextStyle(
                    fontSize: 10,
                    color: isOver ? Colors.red : color,
                  ),
                ),
                if (isOver)
                  const Text(
                    'Over target',
                    style: TextStyle(
                      fontSize: 9,
                      color: Colors.red,
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: diaCard,
        border: Border.all(color: diaGreen),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          // Calories - Large donut chart
          Expanded(
            flex: 5,
            child: Column(
              children: [
                _buildDonutChart(
                  consumed: calories,
                  target: calorieTarget,
                  color: calories > calorieTarget
                      ? Colors.red
                      : const Color.fromARGB(255, 145, 89, 177),
                  size: 100,
                  strokeWidth: 9,
                  centerText: remaining(
                    calories,
                    calorieTarget,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Calories',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.black,
                  ),
                ),
                Text(
                  '${calories.round()}/${calorieTarget.round()} kcal/day',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 10,
                    color:  Colors.black,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // Macronutrients - Three small donut charts
          Expanded(
            flex: 6,
            child: Column(
              children: [
                macroItem(
                  title: 'Carbs',
                  consumed: carbs,
                  target: carbsTarget,
                  color: const Color.fromARGB(255, 206, 103, 149),
                ),
                const SizedBox(height: 12),
                macroItem(
                  title: 'Protein',
                  consumed: protein,
                  target: proteinTarget,
                  color: const Color.fromARGB(255, 156, 58, 101),
                ),
                const SizedBox(height: 12),
                macroItem(
                  title: 'Fat',
                  consumed: fat,
                  target: fatTarget,
                  color: Color.fromARGB(255, 142, 10, 124),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }



  Future<void> changeServing({
    required Map<String, dynamic> recommendation,
    required String recommendationType,
    required double change,
  }) async {
    final foodName = recommendationType == 'meal'
        ? recommendation['Dish'].toString()
        : recommendation['Food Name'].toString();

    final mealType = categories[selectedCategory];

    final trackingId = getTrackingId(
      foodName: foodName,
      mealType: mealType,
      recommendationType: recommendationType,
    );

    final currentServing = getTrackedServing(trackingId);
    final newServing = currentServing + change;

    if (newServing < 0) return;

    try {
      await firestoreService.updateRecommendationFoodServing(
        recommendationSetId: widget.recommendationSetId!,
        trackingId: trackingId,
        date: widget.selectedDate,
        foodName: foodName,
        mealType: mealType,
        recommendationType: recommendationType,
        servingSize: newServing,
        caloriesPerServing:
            (recommendation['Calories'] as num).toDouble(),
        carbsPerServing: (
          recommendationType == 'meal'
              ? recommendation['Carbs'] as num
              : recommendation['Carbohydrates'] as num
        ).toDouble(),
        proteinPerServing:
            (recommendation['Protein'] as num).toDouble(),
        fatPerServing:
            (recommendation['Fat'] as num).toDouble(),
      );

      if (!mounted) return;

      await loadDailyTracking();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update serving: $e')),
      );
    }
  }

  bool isLoading = false;
  String? errorMessage;

  final List<String> categories = [
    'Breakfast',
    'Lunch',
    'Dinner',
    'Snack',
  ];
  
  Map<String, double>? get selectedMealTargets {
    final daily = widget.result;

    if (daily == null) return null;

    final mealType = categories[selectedCategory];

    return {
      'calories': MealDistribution.getTarget(
        dailyTarget: daily.tdee,
        mealType: mealType,
      ),
      'carbs': MealDistribution.getTarget(
        dailyTarget: daily.carbs,
        mealType: mealType,
      ),
      'protein': MealDistribution.getTarget(
        dailyTarget: daily.protein,
        mealType: mealType,
      ),
      'fat': MealDistribution.getTarget(
        dailyTarget: daily.fat,
        mealType: mealType,
      ),
    };
  }
  
  Future<void> loadRecommendations() async {
    final targets = selectedMealTargets;

    if (widget.recommendationSetId == null) {
      setState(() {
        isLoading = false;
        recommendedMeals = [];
        recommendedFoods = [];
        errorMessage = 'No saved recommendations for this date.';
      });
      return;
    }

    if (targets == null) {
      setState(() {
        errorMessage = 'Please calculate your TDEE first.';
        recommendedMeals = [];
        recommendedFoods = [];
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final mealType = categories[selectedCategory];

      // Step 1: Check for previously saved recommendations
      final savedRecommendations =
          await firestoreService.getSavedRecommendations(
        recommendationSetId: widget.recommendationSetId!,
        category: mealType,
        date: widget.selectedDate,
      );

      List<dynamic> meals;
      List<dynamic> foods;

      if (savedRecommendations != null) {
        // Step 2: Use existing recommendations
        meals = List<dynamic>.from(
          savedRecommendations['meals'] ?? [],
        );

        foods = List<dynamic>.from(
          savedRecommendations['foods'] ?? [],
        );

      } else {
        // Step 3: Generate recommendations if none exist
        final profile = await firestoreService.getUserProfile();

        final diabetesType =
            profile?['diabetesType']?.toString();

        if (diabetesType == null || diabetesType.isEmpty) {
          throw Exception(
            'Please complete your diabetes profile first.',
          );
        }

        meals = await recommendationService.getMealRecommendation(
          mealType: mealType,
          calories: targets['calories']!,
          carbs: targets['carbs']!,
          protein: targets['protein']!,
          fat: targets['fat']!,
        );

        foods = await recommendationService.getFoodRecommendations(
          calories: targets['calories']!,
          carbs: targets['carbs']!,
          protein: targets['protein']!,
          fat: targets['fat']!,
          diabetesType: diabetesType,
        );

        // Step 4: Save generated recommendations
        await firestoreService.saveRecommendations(
          recommendationSetId: widget.recommendationSetId!,
          category: mealType,
          meals: meals,
          foods: foods,
          date: widget.selectedDate,
        );
      }

      if (!mounted) return;

      setState(() {
        recommendedMeals = meals;
        recommendedFoods = foods;
      });

    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
      });

    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // Load today's food tracking records
  Future<void> loadDailyTracking() async {
    try {
      final foods = widget.recommendationSetId != null
          ? await firestoreService.getRecommendationFoodTracking(
              recommendationSetId: widget.recommendationSetId!,
              date: widget.selectedDate,
            )
          : await firestoreService.getDailyFoodTracking(
              date: widget.selectedDate,
            );

      if (!mounted) return;

      setState(() {
        dailyFoods = foods;
      });
    } catch (e) {
      if (!mounted) return;
      debugPrint('Daily Tracking Error: $e');
    }
  }

  //Manual Food Add
  Future<void> changeManualServing({
    required Map<String, dynamic> food,
    required double change,
  }) async {
    final currentServing =
        (food['servingSize'] as num).toDouble();

    final newServing = currentServing + change;

    if (newServing < 0) return;

    if (currentServing <= 0) return;

    final trackingId = food['id'].toString();

    // Get original nutrient values per serving
    final calories =
        (food['calories'] as num).toDouble() / currentServing;
    final carbs =
        (food['carbs'] as num).toDouble() / currentServing;
    final protein =
        (food['protein'] as num).toDouble() / currentServing;
    final fat =
        (food['fat'] as num).toDouble() / currentServing;

    try {
      if (widget.recommendationSetId != null) {
        await firestoreService.updateRecommendationFoodServing(
          recommendationSetId: widget.recommendationSetId!,
          trackingId: trackingId,
          date: widget.selectedDate,
          foodName: food['foodName'].toString(),
          mealType: food['mealType'].toString(),
          recommendationType: 'Manual',
          servingSize: newServing,
          caloriesPerServing: calories,
          carbsPerServing: carbs,
          proteinPerServing: protein,
          fatPerServing: fat,
        );
      } else {
        await firestoreService.updateFoodServing(
          trackingId: trackingId,
          foodName: food['foodName'].toString(),
          mealType: food['mealType'].toString(),
          recommendationType: 'Manual',
          servingSize: newServing,
          caloriesPerServing: calories,
          carbsPerServing: carbs,
          proteinPerServing: protein,
          fatPerServing: fat,
          date: widget.selectedDate,
        );
      }

      if (!mounted) return;

      await loadDailyTracking();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update serving: $e')),
      );
    }
  }

  Future<void> loadFoodDatabase() async {
    try {
      final foods = await foodDatabaseService.loadFoods(
        diabetesType: 'No Diabetes',
      );

      if (!mounted) return;

      setState(() {
        foodDatabase = foods;
      });
    } catch (e) {
      debugPrint('Food Database Error: $e');

      if (!mounted) return;

      setState(() {
        foodDatabase = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: diaMint,

      appBar: AppBar(
        backgroundColor: diaMint,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: diaGreen),
          onPressed: () => Navigator.pop(context),
        ),
        title: const SizedBox.shrink(),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              const Center(
                child: Text(
                  'FOOD RECOMMENDATIONS',
                  style: TextStyle(
                    color: diaGreen,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // Meal category selector
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: diaGreen),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: List.generate(
                    categories.length,
                    (index) {
                      final isSelected =
                          selectedCategory == index;

                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            if (selectedCategory == index) return;

                            setState(() {
                              selectedCategory = index;
                            });

                            loadRecommendations();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? diaGreen
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: Text(
                              categories[index],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected
                                    ? Colors.white
                                    : diaGreen,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 18),

              _buildDailyNutritionSummary(),

              const SizedBox(height: 22),

              Text(
                '${categories[selectedCategory]} Recommendations',
                style: const TextStyle(
                  color: diaGreen,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              _buildMealRecommendation(),

              const SizedBox(height: 20),

              const Text(
                'Recommended Foods',
                style: TextStyle(
                  color: diaGreen,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              _buildFoodRecommendations(),
              const SizedBox(height: 20),
              _buildManualFoods(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMealRecommendation() {
    if (isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (errorMessage != null) {
      return _buildPlaceholderCard(
        'Recommendation Error',
        errorMessage!,
      );
    }

    if (recommendedMeals.isEmpty) {
      return _buildPlaceholderCard(
        'Meal Recommendation',
        'No recommendation available.',
      );
    }

    final meal = recommendedMeals.first;

    final mealTrackingId = getTrackingId(
      foodName: meal['Dish'].toString(),
      mealType: categories[selectedCategory],
      recommendationType: 'meal',
    );

    final mealServing = getTrackedServing(mealTrackingId);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: diaGreen),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: getMealImagePath(meal['Dish'].toString()) != null
                ? Image.asset(
                    getMealImagePath(meal['Dish'].toString())!,
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.restaurant,
                        color: diaGreen,
                        size: 50,
                      );
                    },
                  )
                : const Icon(
                    Icons.restaurant,
                    color: diaGreen,
                    size: 50,
                  ),
          ),
          const SizedBox(height: 12),
          Text(
            meal['Dish']?.toString() ?? 'Recommended Meal',
            style: const TextStyle(
              color: diaGreen,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${formatNutrition(meal['Calories'])} kcal',
            style: const TextStyle(
              color: diaGreen,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          Text('Carbs: ${formatNutrition(meal['Carbs'])} g'),
          Text('Protein: ${formatNutrition(meal['Protein'])} g'),
          Text('Fat: ${formatNutrition(meal['Fat'])} g'),
          Text('Glycemic Index: ${meal['Glycemic Index']}'),

          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                onPressed: mealServing > 0
                    ? () {
                        changeServing(
                          recommendation: meal,
                          recommendationType: 'meal',
                          change: -0.5,
                        );
                      }
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
                color: diaGreen,
              ),

              Text(
                mealServing.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: diaGreen,
                ),
              ),

              IconButton(
                onPressed: () {
                  changeServing(
                    recommendation: meal,
                    recommendationType: 'meal',
                    change: 0.5,
                  );
                },
                icon: const Icon(Icons.add_circle_outline),
                color: diaGreen,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFoodRecommendations() {
    if (isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (errorMessage != null) {
      return _buildPlaceholderCard(
        'Food Recommendations',
        errorMessage!,
      );
    }

    if (recommendedFoods.isEmpty) {
      return _buildPlaceholderCard(
        'Food Recommendations',
        'No food recommendations available.',
      );
    }

    return Column(
      children: recommendedFoods.map((food) {
        final foodTrackingId = getTrackingId(
          foodName: food['Food Name'].toString(),
          mealType: categories[selectedCategory],
          recommendationType: 'food',
        );

        final foodServing = getTrackedServing(foodTrackingId);

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: diaGreen),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 65,
                height: 65,
                decoration: BoxDecoration(
                  color: diaCard,
                  border: Border.all(color: diaGreen),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: getFoodImagePath(food['Food Name'].toString()) != null
                      ? Image.asset(
                          getFoodImagePath(food['Food Name'].toString())!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(Icons.restaurant, color: diaGreen);
                          },
                        )
                      : const Icon(Icons.restaurant, color: diaGreen),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      food['Food Name']?.toString() ?? 'Unknown Food',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: diaGreen,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),

                    Text('${formatNutrition(food['Calories'])} kcal'),
                    
                    Text(
                      'Carbs: ${formatNutrition(food['Carbohydrates'])}g',
                      style: const TextStyle(fontSize: 11),
                    ),

                    Text(
                      'Protein: ${formatNutrition(food['Protein'])}g',
                      style: const TextStyle(fontSize: 11),
                    ),

                    Text(
                      'Fat: ${formatNutrition(food['Fat'])}g',
                      style: const TextStyle(fontSize: 11),
                    ),

                    Text(
                      'GI: ${food['Glycemic Index']}',
                      style: const TextStyle(fontSize: 11),
                    ),

                    const SizedBox(height: 10),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          onPressed: foodServing > 0
                              ? () {
                                  changeServing(
                                    recommendation: food,
                                    recommendationType: 'food',
                                    change: -0.5,
                                  );
                                }
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                          color: diaGreen,
                        ),

                        Text(
                          foodServing.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: diaGreen,
                          ),
                        ),

                        IconButton(
                          onPressed: () {
                            changeServing(
                              recommendation: food,
                              recommendationType: 'food',
                              change: 0.5,
                            );
                          },
                          icon: const Icon(Icons.add_circle_outline),
                          color: diaGreen,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
  
  Widget _buildManualFoods() {
    final mealType = categories[selectedCategory];

    final manualFoods = dailyFoods.where((food) {
      return food['recommendationType'] == 'Manual' &&
          food['mealType'] == mealType;
    }).toList();

    if (manualFoods.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Manually Added Foods',
          style: TextStyle(
            color: diaGreen,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),

        ...manualFoods.map((food) {
          final serving = (food['servingSize'] as num).toDouble();

          final databaseFood = foodDatabase.firstWhere(
            (item) =>
                item['foodName'].toString().toLowerCase() ==
                food['foodName'].toString().toLowerCase(),
            orElse: () => {},
          );

          final gi = databaseFood['glycemicIndex'];

          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: diaGreen),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 65,
                  height: 65,
                  decoration: BoxDecoration(
                    color: diaCard,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.restaurant,
                    color: diaGreen,
                    size: 32,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        food['foodName']?.toString() ??
                            'Unknown Food',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: diaGreen,
                          fontSize: 13,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        '${formatNutrition(food['calories'])} kcal',
                      ),

                      Text(
                        'Carbs: ${formatNutrition(food['carbs'])}g',
                        style: const TextStyle(fontSize: 11),
                      ),

                      Text(
                        'Protein: ${formatNutrition(food['protein'])}g',
                        style: const TextStyle(fontSize: 11),
                      ),

                      Text(
                        'Fat: ${formatNutrition(food['fat'])}g',
                        style: const TextStyle(fontSize: 11),
                      ),

                      Text(
                        'GI: ${gi ?? 'Not available'}',
                        style: const TextStyle(fontSize: 11),
                      ),

                      const SizedBox(height: 10),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            onPressed: serving > 0
                                ? () {
                                    changeManualServing(
                                      food: food,
                                      change: -0.5,
                                    );
                                  }
                                : null,
                            icon: const Icon(
                              Icons.remove_circle_outline,
                            ),
                            color: diaGreen,
                          ),

                          Text(
                            serving.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: diaGreen,
                            ),
                          ),

                          IconButton(
                            onPressed: () {
                              changeManualServing(
                                food: food,
                                change: 0.5,
                              );
                            },
                            icon: const Icon(
                              Icons.add_circle_outline,
                            ),
                            color: diaGreen,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPlaceholderCard(String title, String description) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: diaGreen),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: diaGreen,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
