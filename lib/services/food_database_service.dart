import 'dart:convert';
import 'package:flutter/services.dart';

class FoodDatabaseService {
  static const String _assetPath = 'assets/data/food_database.json';

  Future<List<Map<String, dynamic>>> loadFoods({
    required String diabetesType,
  }) async {
    if (diabetesType.trim().isEmpty) {
      throw Exception('Diabetes type is not available.');
    }

    // Load food database from JSON asset
    final String jsonString = await rootBundle.loadString(_assetPath);
    final List<dynamic> jsonData = jsonDecode(jsonString);

    // Keep only foods available in Malaysia
    List<Map<String, dynamic>> foods = jsonData
        .map((item) => Map<String, dynamic>.from(item))
        .where((food) {
          final availability =
              food['malaysianAvailability']?.toString().toLowerCase();

          return availability == 'yes';
        })
        .toList();

    // Apply diabetes suitability filter
    if (diabetesType.toLowerCase() != 'no diabetes') {
      foods = foods.where((food) {
        return (food['suitableForDiabetes'] as num?)?.toInt() == 1;
      }).toList();
    }

    return foods;
  }
}
