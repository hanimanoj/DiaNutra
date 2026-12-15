import 'package:flutter/material.dart';
import '../../../services/food_database_service.dart';
import '../../services/firestore_service.dart';

class FoodSearchPage extends StatefulWidget {
  final String diabetesType;
  final DateTime selectedDate;

  const FoodSearchPage({
    super.key,
    required this.diabetesType,
    required this.selectedDate,
  });

  @override
  State<FoodSearchPage> createState() => _FoodSearchPageState();
}

class _FoodSearchPageState extends State<FoodSearchPage> {
  final FoodDatabaseService _foodService = FoodDatabaseService();
  final TextEditingController _searchController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();

  List<Map<String, dynamic>> _allFoods = [];
  List<Map<String, dynamic>> _filteredFoods = [];

  bool _isLoading = true;
  bool _isAddingFood = false;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadFoods();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFoods() async {
    try {
      final foods = await _foodService.loadFoods(
        diabetesType: widget.diabetesType,
      );

      if (!mounted) return;

      setState(() {
        _allFoods = foods;
        _filteredFoods = foods;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _searchFoods(String query) {
    final searchQuery = query.toLowerCase().trim();

    setState(() {
      _filteredFoods = _allFoods.where((food) {
        final foodName =
            food['foodName']?.toString().toLowerCase() ?? '';

        return foodName.contains(searchQuery);
      }).toList();
    });
  }

  Widget _buildNutrient(String label, dynamic value, String unit) {
    final number = (value as num?)?.toDouble() ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '${number.toStringAsFixed(1)} $unit',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildFoodCard(Map<String, dynamic> food) {
    final foodName = food['foodName']?.toString() ?? 'Unknown Food';
    final calories = food['calories'] ?? 0;
    final carbs = food['carbs'] ?? 0;
    final protein = food['protein'] ?? 0;
    final fat = food['fat'] ?? 0;
    final gi = food['glycemicIndex'] ?? 0;
    final glycemicScale = food['glycemicScale']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 65,
                  height: 65,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC9DFCD),
                    border: Border.all(
                      color: const Color(0xFF176744),
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: food['imagePath'] != null &&
                            food['imagePath'].toString().isNotEmpty
                        ? Image.asset(
                            food['imagePath'].toString(),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.restaurant,
                                color: Color(0xFF176744),
                                size: 32,
                              );
                            },
                          )
                        : const Icon(
                            Icons.restaurant,
                            color: Color(0xFF176744),
                            size: 32,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    foodName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF176744),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildNutrient('Calories', calories, 'kcal'),
                _buildNutrient('Carbs', carbs, 'g'),
                _buildNutrient('Protein', protein, 'g'),
                _buildNutrient('Fat', fat, 'g'),
              ],
            ),

            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.show_chart,
                  size: 17,
                  color: Color(0xFF176744),
                ),
                const SizedBox(width: 5),
                Text(
                  'Glycemic Index: $gi${glycemicScale.isNotEmpty ? ' ($glycemicScale)' : ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black87,
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                onPressed: _isAddingFood
                  ? null
                  : () => _showAddFoodDialog(food),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF176744),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Add Food'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8FBE5),
      appBar: AppBar(
        title: const Text(
          'Search Food',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFFE8FBE5),
        foregroundColor: const Color(0xFF176744),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Unable to load food database.\n$_errorMessage',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: TextField(
                        controller: _searchController,
                        onChanged: _searchFoods,
                        decoration: InputDecoration(
                          hintText: 'Search food name...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                    _searchFoods('');
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Available Foods',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${_filteredFoods.length} foods',
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    Expanded(
                      child: _filteredFoods.isEmpty
                          ? const Center(
                              child: Text('No food found.'),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              itemCount: _filteredFoods.length,
                              itemBuilder: (context, index) {
                                return _buildFoodCard(
                                  _filteredFoods[index],
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }

  Future<void> _showAddFoodDialog(Map<String, dynamic> food) async {
    DateTime targetDate = widget.selectedDate;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final selectedDate = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
      widget.selectedDate.day,
    );

    if (selectedDate.isBefore(today)) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Confirm Date'),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
                tooltip: 'Cancel',
              ),
            ],
          ),
          content: const Text(
            'You are adding food to a previous date. '
            'Do you want to continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Selected Date'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Add to Today'),
            ),
          ],
        ),
      );

      if (choice == null) return;

      if (choice == true) {
        targetDate = today;
      }
    }
    
    final dailyCalculation =
      await _firestoreService.getTodayDailyCalculation(date: targetDate,
    );

    if (!mounted) return;

    if (dailyCalculation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please calculate your TDEE first before adding food.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    String selectedMeal = 'Breakfast';
    double servingSize = 1.0;

    final meals = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final calories = (food['calories'] as num).toDouble();
            final carbs = (food['carbs'] as num).toDouble();
            final protein = (food['protein'] as num).toDouble();
            final fat = (food['fat'] as num).toDouble();

            return AlertDialog(
              title: const Text(
                'Add Food to Daily Tracking',
                style: TextStyle(
                  color: Color(0xFF176744),
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      food['foodName'].toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 16),

                    const Text('Meal Category'),
                    const SizedBox(height: 6),

                    DropdownButtonFormField<String>(
                      value: selectedMeal,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      items: meals.map((meal) {
                        return DropdownMenuItem(
                          value: meal,
                          child: Text(meal),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedMeal = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 18),
                    const Text('Serving Size'),

                    Row(
                      children: [
                        IconButton(
                          onPressed: servingSize > 0.5
                              ? () {
                                  setDialogState(() {
                                    servingSize -= 0.5;
                                  });
                                }
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Expanded(
                          child: Text(
                            '${servingSize.toStringAsFixed(1)} serving',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setDialogState(() {
                              servingSize += 0.5;
                            });
                          },
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),

                    const Divider(height: 24),

                    const Text(
                      'Nutrition Preview',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),

                    _previewRow('Calories', calories * servingSize, 'kcal'),
                    _previewRow('Carbs', carbs * servingSize, 'g'),
                    _previewRow('Protein', protein * servingSize, 'g'),
                    _previewRow('Fat', fat * servingSize, 'g'),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF176744),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.pop(dialogContext, {
                      'mealType': selectedMeal,
                      'servingSize': servingSize,
                    });
                  },
                  child: const Text('Add to Daily Tracking'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null) return;

    await _saveManualFood(
      food: food,
      mealType: result['mealType'],
      servingSize: result['servingSize'],
      date: targetDate,
    );
  }

  Widget _previewRow(String label, double value, String unit) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            '${value.toStringAsFixed(1)} $unit',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Future<void> _saveManualFood({
    required Map<String, dynamic> food,
    required String mealType,
    required double servingSize,
    required DateTime date,
  }) async {
    if (_isAddingFood) return;

    final dailyCalculation =
        await _firestoreService.getTodayDailyCalculation(
      date: date,
    );

    if (dailyCalculation == null) {
      throw Exception(
        'Please calculate your TDEE before adding food.',
      );
    }

    setState(() => _isAddingFood = true);

    try {
      final recommendationSetId =
          await _firestoreService.getLatestRecommendationSetId(
        date: date,
      );

      final foodName = food['foodName'].toString();

      final trackingId = Uri.encodeComponent(
        'Manual-$mealType-$foodName',
      );

      final calories = (food['calories'] as num).toDouble();
      final carbs = (food['carbs'] as num).toDouble();
      final protein = (food['protein'] as num).toDouble();
      final fat = (food['fat'] as num).toDouble();

      if (recommendationSetId != null) {
        await _firestoreService.updateRecommendationFoodServing(
          recommendationSetId: recommendationSetId,
          trackingId: trackingId,
          foodName: foodName,
          mealType: mealType,
          recommendationType: 'Manual',
          servingSize: servingSize,
          caloriesPerServing: calories,
          carbsPerServing: carbs,
          proteinPerServing: protein,
          fatPerServing: fat,
          date: date,
        );
      } else {
        await _firestoreService.updateFoodServing(
          trackingId: trackingId,
          foodName: foodName,
          mealType: mealType,
          recommendationType: 'Manual',
          servingSize: servingSize,
          caloriesPerServing: calories,
          carbsPerServing: carbs,
          proteinPerServing: protein,
          fatPerServing: fat,
          date: date,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$foodName added to $mealType!'),
          backgroundColor: const Color(0xFF176744),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add food: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isAddingFood = false);
      }
    }
  }

}
