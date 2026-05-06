import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/diet_plan.dart';
import '../models/user_profile.dart';
import 'llm_service.dart';

abstract class DietPlanService {
  Future<DietPlanResult> getWeeklyPlan(
    UserProfile profile, {
    bool forceRefresh = false,
  });
}

class DietPlanResult {
  const DietPlanResult({
    required this.plan,
    this.isFallback = false,
    this.fromCache = false,
    this.message,
  });

  final WeeklyDietPlan plan;
  final bool isFallback;
  final bool fromCache;
  final String? message;
}

class DietService implements DietPlanService {
  DietService({
    required LlmService llmService,
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _llmService = llmService,
       _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static const Duration cacheTtl = Duration(days: 7);

  final LlmService _llmService;
  final Future<SharedPreferences> Function() _preferencesProvider;

  @override
  Future<DietPlanResult> getWeeklyPlan(
    UserProfile profile, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cachedPlan = await _readCachedPlan(profile);
      if (cachedPlan != null) {
        return DietPlanResult(plan: cachedPlan, fromCache: true);
      }
    }

    if (!_llmService.isConfigured) {
      return DietPlanResult(
        plan: fallbackPlan(profile),
        isFallback: true,
        message:
            'Add GROQ_API_KEY to .env to generate a fresh personalized plan.',
      );
    }

    try {
      final plan = await _llmService.generateDietPlan(profile);
      await _writeCachedPlan(profile, plan);
      return DietPlanResult(plan: plan);
    } catch (error) {
      debugPrint('Diet plan generation failed: $error');
      return DietPlanResult(
        plan: fallbackPlan(profile),
        isFallback: true,
        message:
            'AI plan generation is unavailable right now. Showing a safe starter plan.',
      );
    }
  }

  Future<WeeklyDietPlan?> _readCachedPlan(UserProfile profile) async {
    final preferences = await _preferencesProvider();
    final raw = preferences.getString(_cacheKey(profile));
    if (raw == null) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final cachedAtRaw = decoded['cached_at'];
      final planRaw = decoded['plan'];
      if (cachedAtRaw is! String || planRaw is! Map<String, dynamic>) {
        return null;
      }

      final cachedAt = DateTime.tryParse(cachedAtRaw);
      if (cachedAt == null || DateTime.now().difference(cachedAt) > cacheTtl) {
        await preferences.remove(_cacheKey(profile));
        return null;
      }

      return WeeklyDietPlan.fromJson(planRaw);
    } catch (_) {
      await preferences.remove(_cacheKey(profile));
      return null;
    }
  }

  Future<void> _writeCachedPlan(
    UserProfile profile,
    WeeklyDietPlan plan,
  ) async {
    final preferences = await _preferencesProvider();
    await preferences.setString(
      _cacheKey(profile),
      jsonEncode({
        'cached_at': DateTime.now().toIso8601String(),
        'plan': plan.toJson(),
      }),
    );
  }

  String _cacheKey(UserProfile profile) {
    return [
      'weekly_diet_plan',
      profile.id,
      profile.personalizationHash,
      _llmService.cacheKeySegment,
    ].join('_');
  }

  static WeeklyDietPlan fallbackPlan(UserProfile profile) {
    final target = profile.estimatedDailyCalories;
    final breakfastCalories = (target * 0.24).round();
    final lunchCalories = (target * 0.32).round();
    final dinnerCalories = (target * 0.30).round();
    final snackCalories = (target * 0.14).round();
    final notes = _restrictionNote(profile);
    final proteins = _proteinSet(profile);
    final breakfasts = _breakfastSet(profile);

    final days = <DietDayPlan>[];
    for (var index = 0; index < _dayNames.length; index += 1) {
      days.add(
        DietDayPlan(
          day: _dayNames[index],
          breakfast: DietMeal(
            name: breakfasts[index % breakfasts.length],
            calories: breakfastCalories,
            description:
                'Balanced morning meal with fiber and steady energy. $notes',
          ),
          lunch: DietMeal(
            name: '${proteins[index % proteins.length]} power bowl',
            calories: lunchCalories,
            description:
                'Lean protein, vegetables, and slow carbs for your ${profile.goal.toLowerCase()} goal. $notes',
          ),
          dinner: DietMeal(
            name: '${proteins[(index + 2) % proteins.length]} dinner plate',
            calories: dinnerCalories,
            description:
                'Simple evening plate with colorful vegetables and measured portions. $notes',
          ),
          snacks: DietMeal(
            name: _snackSet(profile)[index % _snackSet(profile).length],
            calories: snackCalories,
            description:
                'A light snack to manage hunger between meals without overloading calories. $notes',
          ),
        ),
      );
    }

    return WeeklyDietPlan(week: days);
  }
}

const List<String> _dayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

List<String> _proteinSet(UserProfile profile) {
  final diet = profile.dietaryPreference.toLowerCase();
  if (diet.contains('vegan')) {
    return ['Lentil', 'Chickpea', 'Tofu', 'Bean', 'Quinoa'];
  }
  if (diet.contains('vegetarian')) {
    return ['Paneer-free lentil', 'Chickpea', 'Egg', 'Tofu', 'Bean'];
  }
  if (diet.contains('pescatarian')) {
    return ['Grilled fish', 'Tuna', 'Salmon', 'Lentil', 'Chickpea'];
  }
  return ['Grilled chicken', 'Lentil', 'Egg', 'Lean beef', 'Chickpea'];
}

List<String> _breakfastSet(UserProfile profile) {
  final allergies = profile.allergies.map((item) => item.toLowerCase()).toSet();
  if (allergies.contains('gluten') || allergies.contains('wheat')) {
    return [
      'Rice porridge with berries',
      'Egg and potato breakfast plate',
      'Quinoa fruit bowl',
    ];
  }
  if (allergies.contains('dairy')) {
    return [
      'Oats with berries and seeds',
      'Egg and avocado toast',
      'Fruit quinoa breakfast bowl',
    ];
  }
  return [
    'Oats with berries',
    'Greek yogurt fruit bowl',
    'Egg and whole-grain toast plate',
  ];
}

List<String> _snackSet(UserProfile profile) {
  final allergies = profile.allergies.map((item) => item.toLowerCase()).toSet();
  if (allergies.contains('nuts')) {
    return ['Fresh fruit cup', 'Roasted chickpeas', 'Cucumber hummus bites'];
  }
  if (allergies.contains('dairy')) {
    return ['Apple with seed butter', 'Roasted chickpeas', 'Fruit and seeds'];
  }
  return ['Apple with nut butter', 'Greek yogurt cup', 'Roasted chickpeas'];
}

String _restrictionNote(UserProfile profile) {
  final allergies = profile.allergies
      .where((item) => item.trim().isNotEmpty)
      .where((item) => item.toLowerCase() != 'none')
      .join(', ');
  if (allergies.isEmpty) {
    return 'Adjust seasoning to preference.';
  }
  return 'Prepared without: $allergies.';
}
