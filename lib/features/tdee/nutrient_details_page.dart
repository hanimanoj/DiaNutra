import 'package:flutter/material.dart';
import '../../models/calculation.dart';
import '../../services/firestore_service.dart';

const Color detailGreen = Color(0xFF176744);
const Color detailMint = Color(0xFFF3FFF0);
const Color detailCardColor = Color(0xFFC9DFCD);

class NutrientDetailsPage extends StatefulWidget {
  final TdeeCalculationResult result;
  final String? recommendationSetId;
  final DateTime selectedDate;

  const NutrientDetailsPage({
    super.key,
    required this.result,
    this.recommendationSetId,
    required this.selectedDate,
  });

  @override
  State<NutrientDetailsPage> createState() =>
      _NutrientDetailsPageState();
}

class _NutrientDetailsPageState extends State<NutrientDetailsPage> {
  final FirestoreService firestoreService = FirestoreService();

  List<Map<String, dynamic>> dailyFoods = [];

  bool isTrackingLoading = false;
  String? trackingError;

  @override
  void initState() {
    super.initState();
    loadDailyTracking();
  }

  Future<void> loadDailyTracking() async {
    setState(() {
      isTrackingLoading = true;
      trackingError = null;
    });

    try {
      final List<Map<String, dynamic>> foods;

      if (widget.recommendationSetId != null) {
        // New tracking structure
        foods = await firestoreService.getRecommendationFoodTracking(
          recommendationSetId: widget.recommendationSetId!,
          date: widget.selectedDate,
        );
      } else {
        // Legacy tracking structure
        foods = await firestoreService.getDailyFoodTracking(
          date: widget.selectedDate,
        );
      }

      if (!mounted) return;

      setState(() {
        dailyFoods = foods;
        isTrackingLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isTrackingLoading = false;
        trackingError = e.toString();
      });
    }
  }

  Widget buildFoodHistory() {
    if (isTrackingLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (trackingError != null) {
      return Text(
        'Unable to load food history: $trackingError',
        style: const TextStyle(color: Colors.red),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...['Breakfast', 'Lunch', 'Dinner', 'Snack'].map((category) {
          final categoryFoods = dailyFoods
              .where((food) => food['mealType'] == category)
              .toList();

          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: detailGreen),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category,
                  style: const TextStyle(
                    color: detailGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 10),

                if (categoryFoods.isEmpty)
                  const Text(
                    'No food recorded.',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  )
                else
                  ...categoryFoods.map((food) {
                    final serving =
                        (food['servingSize'] as num).toDouble();

                    final calories =
                        (food['calories'] as num).toDouble();

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  food['foodName'] ?? 'Unknown Food',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  '${serving.toStringAsFixed(1)} serving(s)',
                                  style: const TextStyle(
                                    color: Colors.black54,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${calories.toStringAsFixed(1)} kcal',
                            style: const TextStyle(
                              color: detailGreen,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          );
        }),
      ],
    );
  }

  // Calculate total nutrients consumed today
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

  Widget nutritionProgress({
    required String title,
    required double consumed,
    required double target,
    required String unit,
    required Color color,
  }) {
    final progress = target > 0
        ? (consumed / target).clamp(0.0, 1.0)
        : 0.0;

    final remaining = target - consumed;
    final isOver = consumed > target;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: detailGreen),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: detailGreen,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${consumed.toStringAsFixed(1)} $unit consumed',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: detailMint,
              valueColor: AlwaysStoppedAnimation<Color>(
                isOver ? Colors.red : color,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            remaining >= 0
                ? '${remaining.toStringAsFixed(1)} $unit remaining'
                : '${remaining.abs().toStringAsFixed(1)} $unit above target',
            style: TextStyle(
              fontSize: 11,
              color: isOver ? Colors.red : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }
  
  String formatNumber(double value) {
    return value.round().toString();
  }

  Widget detailCard({
    required String title,
    required String value,
    required String unit,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: detailGreen),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: detailGreen, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$value $unit',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: detailGreen,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget nutrientRow({
    required String name,
    required double amount,
    required String description,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: detailGreen),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: detailGreen,
                  fontSize: 14,
                ),
              ),
              Text(
                '${amount.toStringAsFixed(1)} g/day',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: detailMint,
      appBar: AppBar(
        backgroundColor: detailMint,
        elevation: 0,
        foregroundColor: detailGreen,
        title: const Text(
          'Nutrient Details',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your Daily Energy Requirements',
              style: TextStyle(
                color: detailGreen,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            detailCard(
              title: 'Basal Metabolic Rate (BMR)',
              value: formatNumber(widget.result.bmr),
              unit: 'kcal/day',
              icon: Icons.monitor_heart_outlined,
            ),
            const SizedBox(height: 10),

            detailCard(
              title: 'Total Daily Energy Expenditure',
              value: formatNumber(widget.result.tdee),
              unit: 'kcal/day',
              icon: Icons.local_fire_department_outlined,
            ),
            const SizedBox(height: 10),

            detailCard(
              title: 'Body Mass Index (BMI)',
              value: widget.result.bmi.toStringAsFixed(1),
              unit: 'kg/m²',
              icon: Icons.monitor_weight_outlined,
            ),

            const SizedBox(height: 24),

            // Nutrition note
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: detailCardColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Note: These values are estimated based on your TDEE '
                'and the macronutrient distribution used by DiaNutra.',
                style: TextStyle(
                  fontSize: 11,
                  color: detailGreen,
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Daily Nutrition Summary
            const Text(
              'Daily Nutrition Summary',
              style: TextStyle(
                color: detailGreen,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Your food intake compared to your daily nutrition targets.',
              style: TextStyle(
                color: Colors.black54,
                fontSize: 11,
              ),
            ),

            const SizedBox(height: 12),

            if (isTrackingLoading)
              const Center(
                child: CircularProgressIndicator(),
              )
            else if (trackingError != null)
              Text(
                'Unable to load tracking: $trackingError',
                style: const TextStyle(color: Colors.red),
              )
            else ...[
              nutritionProgress(
                title: 'Calories',
                consumed: dailyNutritionTotals['calories']!,
                target: widget.result.tdee,
                unit: 'kcal',
                color: const Color.fromARGB(255, 145, 89, 177),
              ),

              const SizedBox(height: 10),

              nutritionProgress(
                title: 'Carbohydrates',
                consumed: dailyNutritionTotals['carbs']!,
                target: widget.result.carbs,
                unit: 'g',
                color: const Color.fromARGB(255, 206, 103, 149),
              ),

              const SizedBox(height: 10),

              nutritionProgress(
                title: 'Protein',
                consumed: dailyNutritionTotals['protein']!,
                target: widget.result.protein,
                unit: 'g',
                color: const Color.fromARGB(255, 156, 58, 101),
              ),

              const SizedBox(height: 10),

              nutritionProgress(
                title: 'Fat',
                consumed: dailyNutritionTotals['fat']!,
                target: widget.result.fat,
                unit: 'g',
                color: const Color.fromARGB(255, 142, 10, 124),
              ),

              const SizedBox(height: 20),

              const Text(
                'Food Consumption History',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: detailGreen,
                ),
              ),

              const SizedBox(height: 12),

              buildFoodHistory(),
            ],
          ],
        ),
      ),
    );
  }
}
