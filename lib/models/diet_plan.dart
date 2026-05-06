class WeeklyDietPlan {
  const WeeklyDietPlan({required this.week});

  final List<DietDayPlan> week;

  factory WeeklyDietPlan.fromJson(Map<String, dynamic> json) {
    final rawWeek = json['week'];
    if (rawWeek is! List) {
      throw const FormatException('Diet plan must include a week list.');
    }
    if (rawWeek.length != 7) {
      throw const FormatException('Diet plan must include exactly seven days.');
    }

    return WeeklyDietPlan(
      week: rawWeek
          .map((day) {
            if (day is! Map<String, dynamic>) {
              throw const FormatException('Each day must be a JSON object.');
            }
            return DietDayPlan.fromJson(day);
          })
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {'week': week.map((day) => day.toJson()).toList(growable: false)};
  }
}

class DietDayPlan {
  const DietDayPlan({
    required this.day,
    required this.breakfast,
    required this.lunch,
    required this.dinner,
    required this.snacks,
  });

  final String day;
  final DietMeal breakfast;
  final DietMeal lunch;
  final DietMeal dinner;
  final DietMeal snacks;

  factory DietDayPlan.fromJson(Map<String, dynamic> json) {
    final day = _readString(json, 'day');
    final rawMeals = json['meals'];
    if (rawMeals is! Map<String, dynamic>) {
      throw FormatException('Meals for $day must be a JSON object.');
    }

    return DietDayPlan(
      day: day,
      breakfast: _readMeal(rawMeals, 'breakfast'),
      lunch: _readMeal(rawMeals, 'lunch'),
      dinner: _readMeal(rawMeals, 'dinner'),
      snacks: _readMeal(rawMeals, 'snacks'),
    );
  }

  List<DietMealEntry> get mealEntries {
    return [
      DietMealEntry(label: 'Breakfast', meal: breakfast),
      DietMealEntry(label: 'Lunch', meal: lunch),
      DietMealEntry(label: 'Dinner', meal: dinner),
      DietMealEntry(label: 'Snacks', meal: snacks),
    ];
  }

  Map<String, dynamic> toJson() {
    return {
      'day': day,
      'meals': {
        'breakfast': breakfast.toJson(),
        'lunch': lunch.toJson(),
        'dinner': dinner.toJson(),
        'snacks': snacks.toJson(),
      },
    };
  }

  static DietMeal _readMeal(Map<String, dynamic> meals, String key) {
    final rawMeal = meals[key];
    if (rawMeal is! Map<String, dynamic>) {
      throw FormatException('Missing or invalid $key meal.');
    }
    return DietMeal.fromJson(rawMeal);
  }
}

class DietMeal {
  const DietMeal({
    required this.name,
    required this.calories,
    required this.description,
  });

  final String name;
  final int calories;
  final String description;

  factory DietMeal.fromJson(Map<String, dynamic> json) {
    final calories = _readCalories(json, 'calories');
    if (calories <= 0) {
      throw const FormatException('Meal calories must be positive.');
    }

    return DietMeal(
      name: _readString(json, 'name'),
      calories: calories,
      description: _readString(json, 'description'),
    );
  }

  Map<String, dynamic> toJson() {
    return {'name': name, 'calories': calories, 'description': description};
  }
}

class DietMealEntry {
  const DietMealEntry({required this.label, required this.meal});

  final String label;
  final DietMeal meal;
}

String _readString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  throw FormatException('Missing or invalid field: $key');
}

int _readCalories(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) {
    final parsed = int.tryParse(value.trim());
    if (parsed != null) return parsed;
  }
  throw FormatException('Missing or invalid field: $key');
}
