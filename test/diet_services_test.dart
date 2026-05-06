import 'package:flutter_test/flutter_test.dart';
import 'package:nutripath/models/chat_message.dart';
import 'package:nutripath/models/diet_plan.dart';
import 'package:nutripath/models/user_profile.dart';
import 'package:nutripath/services/diet_service.dart';
import 'package:nutripath/services/llm_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('UserProfile.fromSupabaseRow', () {
    test('parses numeric and list fields from Supabase rows', () {
      final profile = UserProfile.fromSupabaseRow({
        'id': 'user-1',
        'email': 'amina@test.com',
        'name': 'Amina Khan',
        'age': '24',
        'gender': 'Female',
        'height_cm': '165.5',
        'weight_kg': 60,
        'activity_level': 'Moderate',
        'dietary_preference': 'Vegetarian',
        'allergies': ['Dairy', 'Nuts'],
        'health_conditions': '{None}',
        'goal': 'Fat Loss',
      });

      expect(profile.age, 24);
      expect(profile.heightCm, 165.5);
      expect(profile.weightKg, 60);
      expect(profile.allergies, ['Dairy', 'Nuts']);
      expect(profile.healthConditions, ['None']);
      expect(profile.firstName, 'Amina');
    });
  });

  group('WeeklyDietPlan.fromJson', () {
    test('parses a valid seven-day plan', () {
      final plan = WeeklyDietPlan.fromJson(_samplePlanJson('Power Bowl'));

      expect(plan.week, hasLength(7));
      expect(plan.week.first.day, 'Monday');
      expect(plan.week.first.breakfast.name, 'Power Bowl breakfast');
    });

    test('rejects a day with a missing meal', () {
      final json = _samplePlanJson('Missing Meal');
      final mondayMeals = json['week'][0]['meals'] as Map<String, dynamic>;
      mondayMeals.remove('snacks');

      expect(() => WeeklyDietPlan.fromJson(json), throwsFormatException);
    });

    test('rejects malformed calories', () {
      final json = _samplePlanJson('Bad Calories');
      final breakfast =
          json['week'][0]['meals']['breakfast'] as Map<String, dynamic>;
      breakfast['calories'] = 'many';

      expect(() => WeeklyDietPlan.fromJson(json), throwsFormatException);
    });
  });

  group('DietService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('returns cached plan on repeated requests', () async {
      final llm = _FakeLlmService(plan: _samplePlan('Fresh'));
      final service = DietService(llmService: llm);

      final first = await service.getWeeklyPlan(_profile);
      final second = await service.getWeeklyPlan(_profile);

      expect(first.fromCache, isFalse);
      expect(second.fromCache, isTrue);
      expect(llm.generateCount, 1);
    });

    test('force refresh bypasses cache', () async {
      final llm = _FakeLlmService(plan: _samplePlan('Fresh'));
      final service = DietService(llmService: llm);

      await service.getWeeklyPlan(_profile);
      final refreshed = await service.getWeeklyPlan(
        _profile,
        forceRefresh: true,
      );

      expect(refreshed.fromCache, isFalse);
      expect(llm.generateCount, 2);
    });

    test('returns fallback when Groq is not configured', () async {
      final llm = _FakeLlmService(isConfigured: false);
      final service = DietService(llmService: llm);

      final result = await service.getWeeklyPlan(_profile);

      expect(result.isFallback, isTrue);
      expect(result.plan.week, hasLength(7));
      expect(llm.generateCount, 0);
    });

    test('returns fallback when generation or parsing fails', () async {
      final llm = _FakeLlmService(throwOnGenerate: true);
      final service = DietService(llmService: llm);

      final result = await service.getWeeklyPlan(_profile);

      expect(result.isFallback, isTrue);
      expect(result.plan.week, hasLength(7));
      expect(llm.generateCount, 1);
    });

    test('non-seven-day LLM plans fall back safely', () async {
      final llm = _FakeLlmService(
        throwError: const FormatException(
          'Diet plan must include exactly seven days.',
        ),
      );
      final service = DietService(llmService: llm);

      final result = await service.getWeeklyPlan(_profile);

      expect(result.isFallback, isTrue);
      expect(result.plan.week, hasLength(7));
    });
  });
}

final _profile = UserProfile(
  id: 'user-1',
  email: 'amina@test.com',
  name: 'Amina Khan',
  age: 24,
  gender: 'Female',
  heightCm: 165,
  weightKg: 60,
  activityLevel: 'Moderate',
  dietaryPreference: 'No Restriction',
  allergies: const [],
  healthConditions: const ['None'],
  goal: 'Muscle Gain',
);

WeeklyDietPlan _samplePlan(String prefix) {
  return WeeklyDietPlan.fromJson(_samplePlanJson(prefix));
}

Map<String, dynamic> _samplePlanJson(String prefix) {
  const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  return {
    'week': days.map((day) {
      return {
        'day': day,
        'meals': {
          'breakfast': {
            'name': '$prefix breakfast',
            'calories': 420,
            'description': 'Balanced breakfast with steady energy.',
          },
          'lunch': {
            'name': '$prefix lunch',
            'calories': 620,
            'description': 'Protein-rich lunch with vegetables.',
          },
          'dinner': {
            'name': '$prefix dinner',
            'calories': 580,
            'description': 'Simple dinner aligned with the goal.',
          },
          'snacks': {
            'name': '$prefix snack',
            'calories': 260,
            'description': 'Light snack to manage hunger.',
          },
        },
      };
    }).toList(),
  };
}

class _FakeLlmService implements LlmService {
  _FakeLlmService({
    this.isConfigured = true,
    WeeklyDietPlan? plan,
    this.throwOnGenerate = false,
    this.throwError,
  }) : plan = plan ?? _samplePlan('Generated');

  @override
  final bool isConfigured;

  final WeeklyDietPlan plan;
  final bool throwOnGenerate;
  final Object? throwError;
  int generateCount = 0;

  @override
  String get cacheKeySegment => 'fake-model';

  @override
  Future<String> askNutritionQuestion(
    UserProfile profile,
    String query,
    List<ChatMessage> history,
  ) async {
    return 'Fake answer';
  }

  @override
  Future<WeeklyDietPlan> generateDietPlan(UserProfile profile) async {
    generateCount += 1;
    if (throwError != null) throw throwError!;
    if (throwOnGenerate) throw const LlmException('Failed');
    return plan;
  }
}
