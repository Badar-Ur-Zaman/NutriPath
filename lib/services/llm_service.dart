import 'dart:async';
import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../models/chat_message.dart';
import '../models/diet_plan.dart';
import '../models/user_profile.dart';

abstract class LlmService {
  bool get isConfigured;

  String get cacheKeySegment;

  Future<WeeklyDietPlan> generateDietPlan(UserProfile profile);

  Future<String> askNutritionQuestion(
    UserProfile profile,
    String query,
    List<ChatMessage> history,
  );
}

class LlmException implements Exception {
  const LlmException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'LlmException: $message';
}

class GroqLlmService implements LlmService {
  GroqLlmService({
    required String apiKey,
    this.model = _defaultModel,
    String baseUrl = _defaultBaseUrl,
    http.Client? client,
  }) : _apiKey = apiKey.trim(),
       _chatCompletionsUri = _chatUri(baseUrl),
       _client = client ?? http.Client();

  factory GroqLlmService.fromEnv({http.Client? client}) {
    return GroqLlmService(
      apiKey: dotenv.env['GROQ_API_KEY'] ?? '',
      model: dotenv.env['GROQ_MODEL']?.trim().isNotEmpty == true
          ? dotenv.env['GROQ_MODEL']!.trim()
          : _defaultModel,
      baseUrl: dotenv.env['GROQ_BASE_URL']?.trim().isNotEmpty == true
          ? dotenv.env['GROQ_BASE_URL']!.trim()
          : _defaultBaseUrl,
      client: client,
    );
  }

  static const String _defaultModel = 'openai/gpt-oss-20b';
  static const String _defaultBaseUrl = 'https://api.groq.com/openai/v1';

  final String _apiKey;
  final String model;
  final Uri _chatCompletionsUri;
  final http.Client _client;

  @override
  bool get isConfigured => _apiKey.isNotEmpty;

  @override
  String get cacheKeySegment => '$model:${_usesJsonSchema ? 'schema' : 'json'}';

  bool get _usesJsonSchema {
    return model.toLowerCase().startsWith('openai/gpt-oss');
  }

  @override
  Future<WeeklyDietPlan> generateDietPlan(UserProfile profile) async {
    _ensureConfigured();

    final body = <String, dynamic>{
      'model': model,
      'messages': [
        {
          'role': 'system',
          'content': _usesJsonSchema
              ? _dietPlanSystemPrompt
              : _dietPlanSystemPromptForJsonObject,
        },
        {'role': 'user', 'content': _dietPlanUserPrompt(profile)},
      ],
      'temperature': 0.35,
      'max_completion_tokens': 2800,
    };
    body['response_format'] = _usesJsonSchema
        ? {
            'type': 'json_schema',
            'json_schema': {
              'name': 'weekly_diet_plan',
              'strict': true,
              'schema': _dietPlanSchema,
            },
          }
        : {'type': 'json_object'};

    final content = await _postChatCompletion(body);
    final decoded = jsonDecode(content);
    if (decoded is! Map<String, dynamic>) {
      throw const LlmException('Groq returned a non-object diet plan.');
    }

    return WeeklyDietPlan.fromJson(decoded);
  }

  @override
  Future<String> askNutritionQuestion(
    UserProfile profile,
    String query,
    List<ChatMessage> history,
  ) async {
    _ensureConfigured();

    final recentHistory = history.length > 8
        ? history.sublist(history.length - 8)
        : history;
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': _chatSystemPrompt(profile)},
      ...recentHistory.map((message) => message.toGroqMessage()),
      {'role': 'user', 'content': query},
    ];

    final body = {
      'model': model,
      'messages': messages,
      'temperature': 0.45,
      'max_completion_tokens': 700,
    };

    final content = await _postChatCompletion(body);
    if (content.trim().isEmpty) {
      throw const LlmException('Groq returned an empty chat response.');
    }

    return content.trim();
  }

  Future<String> _postChatCompletion(Map<String, dynamic> body) async {
    final response = await _client
        .post(
          _chatCompletionsUri,
          headers: {
            'Authorization': 'Bearer $_apiKey',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 35));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw LlmException(
        'Groq request failed (${response.statusCode}): '
        '${_shortBody(response.body)}',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const LlmException('Groq returned an invalid response.');
    }

    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) {
      throw const LlmException('Groq response did not include choices.');
    }

    final firstChoice = choices.first;
    if (firstChoice is! Map<String, dynamic>) {
      throw const LlmException('Groq choice was invalid.');
    }

    final message = firstChoice['message'];
    if (message is! Map<String, dynamic>) {
      throw const LlmException('Groq choice did not include a message.');
    }

    final content = message['content'];
    if (content is! String) {
      throw const LlmException('Groq message did not include text content.');
    }

    return content;
  }

  void _ensureConfigured() {
    if (!isConfigured) {
      throw const LlmException(
        'Missing GROQ_API_KEY. Add it to .env to enable AI personalization.',
      );
    }
  }

  static Uri _chatUri(String baseUrl) {
    final normalized = baseUrl.trim().isEmpty ? _defaultBaseUrl : baseUrl.trim();
    final withoutTrailingSlash = normalized.endsWith('/')
        ? normalized.substring(0, normalized.length - 1)
        : normalized;
    return Uri.parse('$withoutTrailingSlash/chat/completions');
  }
}

const String _dietPlanSystemPrompt = '''
You are NutriPath's AI nutrition planner. Create practical weekly meal plans.
You must avoid the user's listed allergies and respect dietary preference, health conditions, and primary goal.
Do not include medical diagnosis or treatment instructions.
For serious health conditions, keep recommendations conservative and suggest checking with a qualified clinician.
Return only JSON that satisfies the provided schema.
''';

const String _dietPlanSystemPromptForJsonObject = '''
You are NutriPath's AI nutrition planner. Create practical weekly meal plans.
You must avoid the user's listed allergies and respect dietary preference, health conditions, and primary goal.
Do not include medical diagnosis or treatment instructions.
For serious health conditions, keep recommendations conservative and suggest checking with a qualified clinician.
Return only a valid JSON object with this exact shape:
{"week":[{"day":"Monday","meals":{"breakfast":{"name":"","calories":0,"description":""},"lunch":{"name":"","calories":0,"description":""},"dinner":{"name":"","calories":0,"description":""},"snacks":{"name":"","calories":0,"description":""}}}]}
Do not wrap the JSON in markdown.
''';

String _dietPlanUserPrompt(UserProfile profile) {
  return '''
Create a personalized seven-day diet plan for this user:
${jsonEncode(profile.toPromptJson())}

Rules:
- Include Monday through Sunday exactly once.
- Include breakfast, lunch, dinner, and snacks for every day.
- Each meal needs a dish name, approximate calories, and one short description.
- Keep daily calories near ${profile.estimatedDailyCalories}.
- Avoid these allergies entirely: ${_listOrNone(profile.allergies)}.
- Respect these health conditions: ${_listOrNone(profile.healthConditions)}.
''';
}

String _chatSystemPrompt(UserProfile profile) {
  return '''
You are NutriPath's AI nutritionist chat assistant.
Personalize answers for this user:
${jsonEncode(profile.toPromptJson())}

Response rules:
- Answer nutrition, meal-planning, grocery, hydration, and habit questions.
- Be concise, practical, and context-aware.
- Avoid any food that conflicts with listed allergies.
- Respect dietary preference and primary goal.
- Do not diagnose, prescribe medication, or override clinician guidance.
- For symptoms, pregnancy, eating disorders, diabetes medication, kidney disease, heart disease, or severe allergies, advise consulting a qualified clinician.
''';
}

String _listOrNone(List<String> values) {
  final meaningful = values
      .where((value) => value.trim().isNotEmpty)
      .where((value) => value.toLowerCase() != 'none')
      .toList(growable: false);
  return meaningful.isEmpty ? 'None' : meaningful.join(', ');
}

String _shortBody(String body) {
  final compact = body.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (compact.length <= 240) return compact;
  return '${compact.substring(0, 240)}...';
}

const Map<String, dynamic> _dietPlanSchema = {
  'type': 'object',
  'additionalProperties': false,
  'required': ['week'],
  'properties': {
    'week': {
      'type': 'array',
      'minItems': 7,
      'maxItems': 7,
      'items': {
        'type': 'object',
        'additionalProperties': false,
        'required': ['day', 'meals'],
        'properties': {
          'day': {
            'type': 'string',
            'enum': [
              'Monday',
              'Tuesday',
              'Wednesday',
              'Thursday',
              'Friday',
              'Saturday',
              'Sunday',
            ],
          },
          'meals': {
            'type': 'object',
            'additionalProperties': false,
            'required': ['breakfast', 'lunch', 'dinner', 'snacks'],
            'properties': {
              'breakfast': _mealSchema,
              'lunch': _mealSchema,
              'dinner': _mealSchema,
              'snacks': _mealSchema,
            },
          },
        },
      },
    },
  },
};

const Map<String, dynamic> _mealSchema = {
  'type': 'object',
  'additionalProperties': false,
  'required': ['name', 'calories', 'description'],
  'properties': {
    'name': {'type': 'string', 'minLength': 2},
    'calories': {'type': 'integer', 'minimum': 50, 'maximum': 1500},
    'description': {'type': 'string', 'minLength': 8, 'maxLength': 180},
  },
};
