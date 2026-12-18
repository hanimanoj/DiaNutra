import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/firestore_service.dart';
import '../../widgets/header.dart';
import '../../widgets/footer.dart';
import '../../main.dart';
import '../../models/calculation.dart';
import '../tdee/userform.dart';
import '../profile/profile_page.dart';
import '../tdee/nutrient_details_page.dart';
import '../meal/meal_recommendation_page.dart';
import '../progress/progress_page.dart';
import '../search/food_search_page.dart';
import '../../widgets/quarterhalf.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color diaGreen = Color(0xFF176744);
const Color diaMint = Color(0xFFF3FFF0);
const Color diaCard = Color(0xFFC9DFCD);
const Color diaButton = Color(0xFF70B99A);
const Color diaBlue = Color(0xFF7B8BD8);

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with RouteAware {
  DateTime selectedDate = DateTime.now();
  int selectedTab = 0;
  TdeeCalculationResult? latestResult;
  String? latestRecommendationSetId;

  List<Map<String, dynamic>> recommendationHistory = [];
  List<Map<String, dynamic>> summaryHistory = [];
  bool isSummaryLoading = true;

  final FirestoreService firestoreService = FirestoreService();

  List<Map<String, dynamic>> dailyFoods = [];
  bool isTrackingLoading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final route = ModalRoute.of(context);

    if (route is PageRoute) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    if (routeObserver.lastPoppedRouteName != '/mfa-sign-in') {
      return;
    }

    routeObserver.lastPoppedRouteName = null;

    showQuarterHalfOnce();
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();

    loadRecommendationHistory();
    loadLatestSummary();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final route = ModalRoute.of(context);

      // Show automatically only if HomePage is currently visible.
      if (route?.isCurrent == true) {
        showQuarterHalfOnce();
      }
    });
  }

  Future<void> showQuarterHalfOnce() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || !mounted) return;

    final prefs = await SharedPreferences.getInstance();
    final popupKey = 'quarter_half_seen_${user.uid}';

    if (!mounted) return;

    final hasSeenPopup = prefs.getBool(popupKey) ?? false;

    if (hasSeenPopup) return;

    // Show popup and wait until user closes it.
    await showQuarterHalf(context);

    // Mark as seen only after the dialog is closed.
    if (!mounted) return;

    await prefs.setBool(popupKey, true);
  }

  Future<void> selectRecommendationSet(int index) async {
    if (index < 0 || index >= recommendationHistory.length) return;

    final selectedSet = recommendationHistory[index];
    final recommendationSetId = selectedSet['id'] as String;

    final result = TdeeCalculationResult(
      bmr: (selectedSet['bmr'] as num).toDouble(),
      tdee: (selectedSet['tdee'] as num).toDouble(),
      bmi: (selectedSet['bmi'] as num).toDouble(),
      carbs: (selectedSet['carbs'] as num).toDouble(),
      protein: (selectedSet['protein'] as num).toDouble(),
      fat: (selectedSet['fat'] as num).toDouble(),
    );

    setState(() {
      isTrackingLoading = true;
    });

    try {
      final foods = await firestoreService.getRecommendationFoodTracking(
        recommendationSetId: recommendationSetId,
        date: selectedDate,
      );

      if (!mounted) return;

      setState(() {
        latestResult = result;
        latestRecommendationSetId = recommendationSetId;
        dailyFoods = foods;
        isTrackingLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isTrackingLoading = false;
      });

      debugPrint('Error selecting recommendation set: $e');
    }
  }

  Future<void> loadRecommendationHistory() async {
    try {
      final history = await firestoreService.getRecommendationSetHistory(
        date: selectedDate,
      );

      if (!mounted) return;

      if (history.isEmpty) {
        final oldResult =
            await firestoreService.getTodayDailyCalculation(
          date: selectedDate,
        );

        final oldFoods =
            await firestoreService.getDailyFoodTracking(
          date: selectedDate,
        );

        if (!mounted) return;

        setState(() {
          recommendationHistory = [];
          latestRecommendationSetId = null;
          latestResult = oldResult;
          dailyFoods = oldFoods;
        });

        return;
      }

      setState(() {
        recommendationHistory = history;
      });

      // Automatically select the latest calculation
      await selectRecommendationSet(history.length - 1);

    } catch (e) {
      debugPrint('Error loading recommendation history: $e');
    }
  }
  
  Future<void> loadDailyTracking() async {
    setState(() {
      isTrackingLoading = true;
    });

    try {
      final recommendationSetId =
          await firestoreService.getLatestRecommendationSetId(
        date: selectedDate,
      );

      List<Map<String, dynamic>> foods = [];

      if (recommendationSetId != null) {
        foods = await firestoreService.getRecommendationFoodTracking(
          recommendationSetId: recommendationSetId,
          date: selectedDate,
        );
      } else {
        foods = await firestoreService.getDailyFoodTracking(
          date: selectedDate,
        );
      }

      if (!mounted) return;

      setState(() {
        dailyFoods = foods;
        latestRecommendationSetId = recommendationSetId;
        isTrackingLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isTrackingLoading = false;
      });

      debugPrint('Daily Tracking Error: $e');
    }
  }

  Future<void> loadSelectedDateData() async {
    await loadRecommendationHistory();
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

  double get remainingCalories {
    if (latestResult == null) return 0;

    final remaining =
        latestResult!.tdee - dailyNutritionTotals['calories']!;

    return remaining > 0 ? remaining : 0;
  }

  double get calorieProgress {
    if (latestResult == null || latestResult!.tdee <= 0) {
      return 0;
    }

    return (dailyNutritionTotals['calories']! / latestResult!.tdee)
        .clamp(0.0, 1.0);
  }

  final List<String> days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  final List<String> tabs = [
    'Home',
    'Progress',
    'Meal',
    'History',
    'Profile',
  ];

  String get formattedDate {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final today = DateTime.now();
    final isToday =
      selectedDate.year == today.year &&
      selectedDate.month == today.month &&
      selectedDate.day == today.day;

    final dateText =
        '${selectedDate.day} ${months[selectedDate.month - 1]} ${selectedDate.year}';

    return isToday ? 'Today, $dateText' : dateText;
  }

  DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  DateTime get startOfWeek {
    final date = dateOnly(selectedDate);
    return date.subtract(Duration(days: date.weekday - 1));
  }

  DateTime dateForDay(int index) {
    return startOfWeek.add(Duration(days: index));
  }

  Future<void> openCalculateTdee() async {
    final dateToCalculate = dateOnly(selectedDate);

    await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (context) => UserFormPage(
          selectedDate: dateToCalculate,
        ),
      ),
    );

    if (!mounted) return;

    // Keep the date selected by the user
    setState(() {
      selectedDate = dateToCalculate;
    });

    // Reload data for the selected date
    await loadRecommendationHistory();
  }

  Future<void> loadLatestSummary() async {
    try {
      final history =
          await firestoreService.getCalorieIntakeHistory();

      if (!mounted) return;

      setState(() {
        summaryHistory = history;
        isSummaryLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSummaryLoading = false;
      });

      debugPrint('Error loading latest summary: $e');
    }
  }

  List<Map<String, dynamic>> get latestSummaryData {
    final sorted = [...summaryHistory]
      ..sort(
        (a, b) => (a['date'] as DateTime)
            .compareTo(b['date'] as DateTime),
      );

    return sorted.length > 5
        ? sorted.sublist(sorted.length - 5)
        : sorted;
  }

  double get latestSummaryAverage {
    final data = latestSummaryData;

    if (data.isEmpty) return 0;

    final total = data.fold<double>(
      0,
      (sum, item) =>
          sum + (item['calories'] as num? ?? 0).toDouble(),
    );

    return total / data.length;
  }

  String get latestSummaryMonth {
    final data = latestSummaryData;

    if (data.isEmpty) return '';

    final date = data.last['date'] as DateTime;

    const months = [
      'January', 'February', 'March', 'April',
      'May', 'June', 'July', 'August',
      'September', 'October', 'November', 'December'
    ];

    return '${months[date.month - 1]} ${date.year}';
  }

  Future<void> selectTab(int index) async {
    setState(() => selectedTab = index);

    if (index == 1) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ProgressPage(),
        ),
      );

      if (!mounted) return;

      setState(() => selectedTab = 0);
      return;
    }

    if (index == 2) {
      try {
        final recommendationSetId =
            await firestoreService.getLatestRecommendationSetId(
          date: selectedDate,
        );

        if (!mounted) return;

        if (latestResult == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please calculate your TDEE first.'),
            ),
          );

          setState(() => selectedTab = 0);
          return;
        }

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MealRecommendationPage(
              result: latestResult,
              selectedDate: selectedDate,
              recommendationSetId: recommendationSetId,
            ),
          ),
        );

        if (!mounted) return;

        await loadDailyTracking();

        setState(() => selectedTab = 0);

      } catch (e) {
        if (!mounted) return;

        setState(() => selectedTab = 0);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to load recommendations: $e')),
        );
      }

      return;
    }
   
    if (index == 3) {
      try {
        final profile = await firestoreService.getUserProfile();
        final diabetesType =
            profile?['diabetesType']?.toString();

        if (!mounted) return;

        if (diabetesType == null || diabetesType.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please complete your profile first.'),
            ),
          );
          setState(() => selectedTab = 0);
          return;
        }
      
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => FoodSearchPage(
              diabetesType: diabetesType,
              selectedDate: selectedDate,
            ),
          ),
        );

        if (!mounted) return;

        await loadDailyTracking();
        await loadLatestSummary();

        setState(() => selectedTab = 0);
      } catch (e) {
        if (!mounted) return;

        setState(() => selectedTab = 0);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to load food search: $e'),
          ),
        );
      }

      return;
    }

    if (index == 4) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ProfilePage(),
        ),
      ).then((_) {
        if (mounted) {
          setState(() => selectedTab = 0);
        }
      });

      return;
    }

    if (index != 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${tabs[index]} page will be developed later'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: diaMint,
      appBar: const DiaNutraHeader(),
      body: SafeArea(
        child: Builder(
          builder: (context) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Greeting and calendar
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RichText(
                              text: TextSpan(
                                style: TextStyle(
                                  fontSize: 17,
                                  color: Colors.black,
                                ),
                                children: [
                                  TextSpan(text: 'Hi '),
                                  TextSpan(
                                    text: FirebaseAuth.instance.currentUser?.displayName
                                            ?.split(' ')
                                            .first ??
                                        'User',
                                    style: const TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  TextSpan(text: ", let's see today's log"),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              formattedDate,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );

                          if (picked != null) {
                            setState(() {
                              selectedDate = dateOnly(picked);
                            });

                            await loadSelectedDateData();
                          }
                        },
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Weekly tracker
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: diaGreen),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: List.generate(7, (index) {
                        final date = dateForDay(index);
                        final isSelected = dateOnly(selectedDate) == date;

                        return Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () async {
                              setState(() {
                                selectedDate = date;
                              });

                              await loadSelectedDateData();
                            },
                            child: Column(
                              children: [
                                Text(
                                  days[index],
                                  style: const TextStyle(
                                    color: diaGreen,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),

                                // Circle status progress
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,

                                    color: Colors.transparent,
                                    border: Border.all(
                                      color: Colors.grey,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: isSelected
                                      ? const Center(
                                          child: Icon(
                                            Icons.circle,
                                            size: 6,
                                            color: Colors.black,
                                          ),
                                        )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Today's nutrition card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    decoration: BoxDecoration(
                      color: diaCard,
                      border: Border.all(color: diaGreen),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Daily Nutrition Details",
                              style: TextStyle(
                                color: diaGreen,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                showQuarterHalf(context);
                              },
                              icon: const Icon(
                                Icons.info_outline,
                                color: diaGreen,
                                size: 22,
                              ),
                              tooltip: 'Quarter-Quarter-Half Guide',
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Calories donut chart
                        Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: Center(
                                child: SizedBox(
                                  width: 104,
                                  height: 104,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox(
                                        width: 104,
                                        height: 104,
                                        child: CircularProgressIndicator(
                                          value: 1,
                                          strokeWidth: 8,
                                          backgroundColor: Colors.transparent,
                                          valueColor: const AlwaysStoppedAnimation<Color>(
                                            Colors.white,
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 104,
                                        height: 104,
                                        child: CircularProgressIndicator(
                                          value: calorieProgress,
                                          strokeWidth: 8,
                                          strokeCap: StrokeCap.round,
                                          backgroundColor: Colors.transparent,
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            dailyNutritionTotals['calories']! > (latestResult?.tdee ?? 0)
                                                ? Colors.red
                                                : const Color.fromARGB(255, 145, 89, 177),
                                          ),
                                        ),
                                      ),
                                      Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            latestResult == null
                                                ? '0'
                                                : remainingCalories.round().toString(),
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const Text(
                                            'kcal left',
                                            style: TextStyle(fontSize: 10),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Calories',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    latestResult == null
                                        ? '0 / 0 kcal/day'
                                        : '${dailyNutritionTotals['calories']!.round().toString()} / '
                                          '${latestResult!.tdee.round().toString()} kcal/day',
                                    style: const TextStyle(
                                      color: Color.fromARGB(255, 0, 0, 0),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        _NutrientBar(
                          label: 'Carbs',
                          amount: latestResult == null
                              ? '0 / 0 g'
                              : '${dailyNutritionTotals['carbs']!.toStringAsFixed(1)} / ${latestResult!.carbs.toStringAsFixed(1)} g',
                          color: dailyNutritionTotals['carbs']! > (latestResult?.carbs ?? 0)
                              ? Colors.red
                              : const Color.fromARGB(255, 206, 103, 149),
                          progress: latestResult == null || latestResult!.carbs <= 0
                              ? 0
                              : dailyNutritionTotals['carbs']! / latestResult!.carbs,
                        ),
                        const SizedBox(height: 12),
                        _NutrientBar(
                          label: 'Protein',
                          amount: latestResult == null
                              ? '0 / 0 g'
                              : '${dailyNutritionTotals['protein']!.toStringAsFixed(1)} / ${latestResult!.protein.toStringAsFixed(1)} g',
                          color: dailyNutritionTotals['protein']! > (latestResult?.protein ?? 0)
                              ? Colors.red
                              : const Color.fromARGB(255, 156, 58, 101),
                          progress: latestResult == null || latestResult!.protein <= 0
                              ? 0
                              : dailyNutritionTotals['protein']! / latestResult!.protein,
                        ),
                        const SizedBox(height: 12),
                        _NutrientBar(
                          label: 'Fat',
                          amount: latestResult == null
                              ? '0 / 0 g'
                              : '${dailyNutritionTotals['fat']!.toStringAsFixed(1)} / ${latestResult!.fat.toStringAsFixed(1)} g',
                          color: dailyNutritionTotals['fat']! > (latestResult?.fat ?? 0)
                              ? Colors.red
                              : Color.fromARGB(255, 142, 10, 124),
                          progress: latestResult == null || latestResult!.fat <= 0
                              ? 0
                              : dailyNutritionTotals['fat']! / latestResult!.fat,
                        ),

                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: latestResult == null
                              ? null
                              : () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => NutrientDetailsPage(
                                        result: latestResult!,
                                        recommendationSetId: latestRecommendationSetId,
                                        selectedDate: selectedDate,
                                      )
                                    ),
                                  ).then((_) async {
                                    if (!mounted) return;

                                    await loadSelectedDateData();
                                  });
                                },
                            child: const Text(
                              '> See all details',
                              style: TextStyle(
                                color: Colors.black54,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 2),

                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton.icon(
                            onPressed: openCalculateTdee,
                            icon: const Icon(Icons.calculate_outlined),
                            label: const Text(
                              'CALCULATE YOUR CALORIE NEEDS',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: diaButton,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              side: const BorderSide(color: diaGreen),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Latest summary
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Your latest summary',
                        style: TextStyle(
                          color: diaGreen,
                          fontSize: 14,
                        ),
                      ),
                      TextButton(
                        onPressed: () => selectTab(1),
                        child: const Text(
                          'See your progress >',
                          style: TextStyle(
                            color: diaGreen,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: diaGreen),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: isSummaryLoading
                        ? const SizedBox(
                            height: 90,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: diaGreen,
                              ),
                            ),
                          )
                        : latestSummaryData.isEmpty
                            ? const SizedBox(
                                height: 125,
                                child: Center(
                                  child: Text(
                                    'Start tracking your meals to see your progress.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.black54,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              )
                            : Row(
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: SizedBox(
                                      height: 90,
                                      child: CustomPaint(
                                        painter: _SummaryChartPainter(
                                          data: latestSummaryData,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 4,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          latestSummaryMonth,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          'Average daily intake',
                                          style: TextStyle(
                                            color: diaBlue,
                                            fontSize: 10,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${latestSummaryAverage.toStringAsFixed(0)} kcal/day',
                                          style: const TextStyle(
                                            color: diaGreen,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          '${latestSummaryData.length} tracked days',
                                          style: const TextStyle(
                                            color: Colors.black54,
                                            fontSize: 9,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                  ),
                ],
              ),
            );
          },
        ),
      ),

      // Bottom navigation
      bottomNavigationBar: DiaNutraFooter(
        currentIndex: selectedTab,
        onTap: selectTab,
      ),
    );
  }
}

class _NutrientBar extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;
  final double progress;

  const _NutrientBar({
    required this.label,
    required this.amount,
    required this.color,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final safeProgress = progress.clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 10),
            ),
            Text(
              amount,
              style: const TextStyle(fontSize: 10),
            ),
          ],
        ),
        const SizedBox(height: 5),

        // Progress bar background with border
        Container(
          width: double.infinity,
          height: 10,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(
              color: color,
              width: 0.8,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: safeProgress,
                heightFactor: 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}


class _SummaryChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> data;

  _SummaryChartPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final values = data
        .map((item) =>
            (item['calories'] as num? ?? 0).toDouble())
        .toList();

    final maxValue = values.reduce(
      (a, b) => a > b ? a : b,
    );

    final maxCalories =
        maxValue <= 0 ? 100.0 : maxValue * 1.2;

    const leftPadding = 35.0;
    const rightPadding = 8.0;
    const topPadding = 8.0;
    const bottomPadding = 25.0;

    final chartWidth =
        size.width - leftPadding - rightPadding;

    final chartHeight =
        size.height - topPadding - bottomPadding;

    final baseline = topPadding + chartHeight;

    final gridPaint = Paint()
      ..color = Colors.grey.shade300
      ..strokeWidth = 0.7;

    final barPaint = Paint()
      ..color = const Color(0xFFB84B50);

    final linePaint = Paint()
      ..color = Colors.orange
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()
      ..color = Colors.orange
      ..style = PaintingStyle.fill;

    const textStyle = TextStyle(
      color: Colors.black54,
      fontSize: 8,
    );

    // Y-axis values and grid lines
    for (int i = 0; i <= 2; i++) {
      final y = topPadding + chartHeight * i / 2;

      canvas.drawLine(
        Offset(leftPadding, y),
        Offset(size.width - rightPadding, y),
        gridPaint,
      );

      final label =
          (maxCalories * (2 - i) / 2).round().toString();

      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: textStyle,
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      painter.paint(
        canvas,
        Offset(
          leftPadding - painter.width - 5,
          y - painter.height / 2,
        ),
      );
    }

    final slotWidth = chartWidth / data.length;
    final barWidth = slotWidth * 0.4;

    final points = <Offset>[];

    for (int i = 0; i < data.length; i++) {
      final value = values[i];

      final barHeight =
          (value / maxCalories) * chartHeight;

      final x = leftPadding +
          slotWidth * i +
          (slotWidth - barWidth) / 2;

      final y = baseline - barHeight;

      // Bar chart
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, barWidth, barHeight),
          const Radius.circular(2),
        ),
        barPaint,
      );

      points.add(
        Offset(x + barWidth / 2, y),
      );

      // X-axis date labels
      final date = data[i]['date'] as DateTime;
      final dateLabel =
          '${date.day}/${date.month}';

      final datePainter = TextPainter(
        text: TextSpan(
          text: dateLabel,
          style: textStyle,
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      datePainter.paint(
        canvas,
        Offset(
          x + (barWidth - datePainter.width) / 2,
          baseline + 5,
        ),
      );
    }

    // Line chart connecting daily calorie intake
    if (points.length > 1) {
      final path = Path()
        ..moveTo(points.first.dx, points.first.dy);

      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }

      canvas.drawPath(path, linePaint);
    }

    // Data points on the line
    for (final point in points) {
      canvas.drawCircle(point, 2.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(
    covariant _SummaryChartPainter oldDelegate,
  ) {
    return oldDelegate.data != data;
  }
}
