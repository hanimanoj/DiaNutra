import 'package:flutter/material.dart';
import '../../models/calculation.dart';
import '../../services/firestore_service.dart';
import '../tdee/nutrient_details_page.dart';
import 'dart:math' as math;

const Color diaGreen = Color(0xFF176744);
const Color diaMint = Color(0xFFF3FFF0);
const Color diaCard = Color(0xFFC9DFCD);
const Color diaButton = Color(0xFF70B99A);

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  final FirestoreService firestoreService = FirestoreService();

  List<Map<String, dynamic>> calorieHistory = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadProgressData();
  }

  Future<void> loadProgressData() async {
    try {
      final history =
          await firestoreService.getCalorieIntakeHistory();

      if (!mounted) return;

      setState(() {
        calorieHistory = history;
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  String formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String formatDay(DateTime date) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[date.weekday - 1];
  }

  Future<void> openDetails(Map<String, dynamic> record) async {
    final values = [
      record['bmr'],
      record['tdee'],
      record['bmi'],
      record['carbs'],
      record['protein'],
      record['fat'],
    ];

    if (values.any((value) => value is! num)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('TDEE details are unavailable for this date.'),
        ),
      );
      return;
    }

    final result = TdeeCalculationResult(
      bmr: (record['bmr'] as num).toDouble(),
      tdee: (record['tdee'] as num).toDouble(),
      bmi: (record['bmi'] as num).toDouble(),
      carbs: (record['carbs'] as num).toDouble(),
      protein: (record['protein'] as num).toDouble(),
      fat: (record['fat'] as num).toDouble(),
    );

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NutrientDetailsPage(
          result: result,
          recommendationSetId:
              record['recommendationSetId'] as String?,
          selectedDate: record['date'] as DateTime,
        ),
      ),
    );
  }

  String get chartMode {
    if (calorieHistory.length > 60) {
      return 'Month';
    } else if (calorieHistory.length > 14) {
      return 'Week';
    }
    return 'Day';
  }

  List<Map<String, dynamic>> get chartData {
    final sorted = [...calorieHistory]
      ..sort(
        (a, b) => (a['date'] as DateTime)
            .compareTo(b['date'] as DateTime),
      );

    if (chartMode == 'Day') {
      return sorted.map((record) {
        final date = record['date'] as DateTime;

        return {
          'label':
              '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}',
          'calories':
              (record['calories'] as num? ?? 0).toDouble(),
        };
      }).toList();
    }

    final Map<String, List<double>> groupedData = {};

    for (final record in sorted) {
      final date = record['date'] as DateTime;
      final calories =
          (record['calories'] as num? ?? 0).toDouble();

      String key;

      if (chartMode == 'Week') {
        final weekStart =
            date.subtract(Duration(days: date.weekday - 1));

        key =
            '${weekStart.year}-${weekStart.month}-${weekStart.day}';
      } else {
        key = '${date.year}-${date.month}';
      }

      groupedData.putIfAbsent(key, () => []);
      groupedData[key]!.add(calories);
    }

    return groupedData.entries.map((entry) {
      final values = entry.value;
      final average =
          values.reduce((a, b) => a + b) / values.length;

      final parts = entry.key.split('-');
      final year = int.parse(parts[0]);
      final month = int.parse(parts[1]);

      String label;

      if (chartMode == 'Week') {
        final day = int.parse(parts[2]);
        label =
            'Wk ${day.toString().padLeft(2, '0')}/${month.toString().padLeft(2, '0')}';
      } else {
        const months = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
        ];

        label = '${months[month - 1]} ${year.toString().substring(2)}';
      }

      return {
        'label': label,
        'calories': average,
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: diaMint,
      appBar: AppBar(
        title: const Text(
          'My Progress',
          style: TextStyle(
            color: diaGreen,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: diaMint,
        elevation: 0,
        automaticallyImplyLeading: true,
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: diaGreen),
            )
          : errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Unable to load progress data.'),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: loadProgressData,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadProgressData,
                  color: diaGreen,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Text(
                        'Calorie Intake',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: diaGreen,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Your daily tracked calorie intake',
                        style: TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 16),

                      buildChartCard(),

                      const SizedBox(height: 25),

                      const Text(
                        'Daily History',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: diaGreen,
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (calorieHistory.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'No progress records yet.\n'
                              'Start tracking your meals to see your progress.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      else
                        ...calorieHistory.map(buildHistoryCard),
                    ],
                  ),
                ),
    );
  }

  Widget buildChartCard() {
    final data = chartData;

    final chartTitle = chartMode == 'Day'
        ? 'Daily Calorie Intake'
        : chartMode == 'Week'
            ? 'Weekly Average Calorie Intake'
            : 'Monthly Average Calorie Intake';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            chartTitle,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: diaGreen,
            ),
          ),
          const SizedBox(height: 20),

          if (data.isEmpty)
            const SizedBox(
              height: 160,
              child: Center(
                child: Text('No calorie data available.'),
              ),
            )
          else
            SizedBox(
              height: 230,
              child: CustomPaint(
                painter: CalorieChartPainter(
                  data: data,
                  xAxisLabel: chartMode,
                ),
                child: const SizedBox.expand(),
              ),
            ),
        ],
      ),
    );
  }

  Widget buildHistoryCard(Map<String, dynamic> record) {
    final date = record['date'] as DateTime;
    final calories = (record['calories'] as num? ?? 0).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: diaCard,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_today, color: diaGreen, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  formatDate(date),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: diaGreen,
                  ),
                ),
              ),
              Text(
                '${calories.toStringAsFixed(0)} kcal',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: diaGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => openDetails(record),
              style: ElevatedButton.styleFrom(
                backgroundColor: diaGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('See All Details'),
            ),
          ),
        ],
      ),
    );
  }
}

class CalorieChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> data;
  final String xAxisLabel;

  CalorieChartPainter({
    required this.data,
    required this.xAxisLabel,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    const leftPadding = 55.0;
    const bottomPadding = 55.0;
    const topPadding = 15.0;
    const rightPadding = 10.0;

    final chartWidth =
        size.width - leftPadding - rightPadding;

    final chartHeight =
        size.height - topPadding - bottomPadding;

    final values = data
        .map((item) =>
            (item['calories'] as num).toDouble())
        .toList();

    final maxValue = values.reduce(
      (a, b) => a > b ? a : b,
    );

    final maxCalories =
        maxValue <= 0 ? 100.0 : maxValue * 1.2;

    final gridPaint = Paint()
      ..color = Colors.grey.shade300
      ..strokeWidth = 1;

    final barPaint = Paint()
      ..color = diaButton;

    const textStyle = TextStyle(
      color: Colors.black54,
      fontSize: 10,
    );

    // Y-axis grid lines and calorie values
    for (int i = 0; i <= 4; i++) {
      final y = topPadding + chartHeight * i / 4;

      canvas.drawLine(
        Offset(leftPadding, y),
        Offset(size.width - rightPadding, y),
        gridPaint,
      );

      final label =
          (maxCalories * (4 - i) / 4).toStringAsFixed(0);

      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: textStyle,
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(
          leftPadding - textPainter.width - 8,
          y - 6,
        ),
      );
    }

    // Y-axis title
    final yTitle = TextPainter(
      text: const TextSpan(
        text: 'Calories (kcal)',
        style: TextStyle(
          color: diaGreen,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    canvas.save();
    canvas.translate(
      12,
      topPadding + chartHeight / 2,
    );
    canvas.rotate(-math.pi / 2);
    yTitle.paint(
      canvas,
      Offset(-yTitle.width / 2, -yTitle.height / 2),
    );
    canvas.restore();

    // Bars and X-axis labels
    final slotWidth = chartWidth / data.length;
    final barWidth = slotWidth * 0.5;

    for (int i = 0; i < data.length; i++) {
      final value = values[i];

      final barHeight =
          (value / maxCalories) * chartHeight;

      final x = leftPadding +
          slotWidth * i +
          (slotWidth - barWidth) / 2;

      final y =
          topPadding + chartHeight - barHeight;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x,
            y,
            barWidth,
            barHeight,
          ),
          const Radius.circular(5),
        ),
        barPaint,
      );

      final labelPainter = TextPainter(
        text: TextSpan(
          text: data[i]['label'].toString(),
          style: textStyle,
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      labelPainter.paint(
        canvas,
        Offset(
          x + (barWidth - labelPainter.width) / 2,
          size.height - bottomPadding + 8,
        ),
      );
    }

    // X-axis title
    final xTitle = TextPainter(
      text: TextSpan(
        text: xAxisLabel,
        style: const TextStyle(
          color: diaGreen,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    xTitle.paint(
      canvas,
      Offset(
        leftPadding + (chartWidth - xTitle.width) / 2,
        size.height - 15,
      ),
    );
  }

  @override
  bool shouldRepaint(
    covariant CalorieChartPainter oldDelegate,
  ) {
    return oldDelegate.data != data ||
        oldDelegate.xAxisLabel != xAxisLabel;
  }
}