import 'dart:convert';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.name,
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.weightKg,
    required this.activityLevel,
    required this.dietaryPreference,
    required this.allergies,
    required this.healthConditions,
    required this.goal,
  });

  final String id;
  final String email;
  final String name;
  final int age;
  final String gender;
  final double heightCm;
  final double weightKg;
  final String activityLevel;
  final String dietaryPreference;
  final List<String> allergies;
  final List<String> healthConditions;
  final String goal;

  factory UserProfile.fromSupabaseRow(Map<String, dynamic> row) {
    return UserProfile(
      id: _readString(row, 'id'),
      email: _readString(row, 'email'),
      name: _readString(row, 'name'),
      age: _readInt(row, 'age'),
      gender: _readString(row, 'gender'),
      heightCm: _readDouble(row, 'height_cm'),
      weightKg: _readDouble(row, 'weight_kg'),
      activityLevel: _readString(row, 'activity_level'),
      dietaryPreference: _readString(row, 'dietary_preference'),
      allergies: _readStringList(row, 'allergies'),
      healthConditions: _readStringList(row, 'health_conditions'),
      goal: _readString(row, 'goal'),
    );
  }

  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'there' : parts.first;
  }

  int get estimatedDailyCalories {
    final normalizedGender = gender.toLowerCase();
    final genderAdjustment = normalizedGender == 'male'
        ? 5
        : normalizedGender == 'female'
        ? -161
        : -78;
    final bmr =
        (10 * weightKg) + (6.25 * heightCm) - (5 * age) + genderAdjustment;
    final maintenance = bmr * _activityMultiplier(activityLevel);
    final adjusted = maintenance + _goalAdjustment(goal);

    return adjusted.clamp(1200, 4500).round();
  }

  String get personalizationHash {
    final payload = jsonEncode({
      'age': age,
      'gender': gender,
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'activity_level': activityLevel,
      'dietary_preference': dietaryPreference,
      'allergies': allergies,
      'health_conditions': healthConditions,
      'goal': goal,
    });

    return payload.codeUnits.fold<int>(0, (hash, unit) {
      return 0x1fffffff & (hash + unit + ((0x0007ffff & hash) << 10));
    }).toRadixString(16);
  }

  Map<String, dynamic> toPromptJson() {
    return {
      'age': age,
      'gender': gender,
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'activity_level': activityLevel,
      'dietary_preference': dietaryPreference,
      'allergies': allergies,
      'health_conditions': healthConditions,
      'goal': goal,
      'estimated_daily_calories': estimatedDailyCalories,
    };
  }

  static String _readString(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    throw FormatException('Missing or invalid profile field: $key');
  }

  static int _readInt(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      if (parsed != null) return parsed;
    }
    throw FormatException('Missing or invalid profile field: $key');
  }

  static double _readDouble(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is num) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value.trim());
      if (parsed != null) return parsed;
    }
    throw FormatException('Missing or invalid profile field: $key');
  }

  static List<String> _readStringList(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value == null) return const [];
    if (value is List) {
      return value
          .whereType<Object>()
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
    }
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty || trimmed == '{}') return const [];
      if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
        return trimmed
            .substring(1, trimmed.length - 1)
            .split(',')
            .map((item) => item.replaceAll('"', '').trim())
            .where((item) => item.isNotEmpty)
            .toList(growable: false);
      }
      return [trimmed];
    }
    throw FormatException('Missing or invalid profile field: $key');
  }
}

double _activityMultiplier(String activityLevel) {
  switch (activityLevel.toLowerCase()) {
    case 'sedentary':
      return 1.2;
    case 'light':
      return 1.375;
    case 'moderate':
      return 1.55;
    case 'active':
      return 1.725;
    case 'very active':
      return 1.9;
    default:
      return 1.35;
  }
}

int _goalAdjustment(String goal) {
  switch (goal.toLowerCase()) {
    case 'weight loss':
    case 'fat loss':
      return -450;
    case 'muscle gain':
      return 300;
    case 'weight maintenance':
      return 0;
    default:
      return 0;
  }
}
