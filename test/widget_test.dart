import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutripath/main.dart';
import 'package:nutripath/models/auth_failure.dart';
import 'package:nutripath/models/chat_message.dart';
import 'package:nutripath/models/diet_plan.dart';
import 'package:nutripath/models/onboarding_data.dart';
import 'package:nutripath/models/signup_profile.dart';
import 'package:nutripath/models/user_profile.dart';
import 'package:nutripath/presentation/screens/chat_screen.dart';
import 'package:nutripath/repositories/profile_repository.dart';
import 'package:nutripath/repositories/auth_repository.dart';
import 'package:nutripath/routes/app_routes.dart';
import 'package:nutripath/services/diet_service.dart';
import 'package:nutripath/services/llm_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('NutriPath app launches on landing screen', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, FakeAuthRepository());

    expect(find.text('NutriPath'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Get Started'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Sign In'), findsOneWidget);
  });

  testWidgets('Get Started opens onboarding flow', (WidgetTester tester) async {
    await _pumpApp(tester, FakeAuthRepository());

    await tester.tap(find.widgetWithText(ElevatedButton, 'Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Let\'s get to\nknow you'), findsOneWidget);
  });

  testWidgets('completed onboarding opens goal selection', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, FakeAuthRepository());

    await tester.tap(find.widgetWithText(ElevatedButton, 'Get Started'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Amina');
    await tester.enterText(find.byType(TextField).at(1), '24');
    await tester.tap(find.text('Female'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Continue'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), '165');
    await tester.enterText(find.byType(TextField).at(1), '60');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Moderate'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('No Restriction'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('None'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Complete Profile'));
    await tester.pumpAndSettle();

    expect(find.text('What\'s your\nprimary goal?'), findsOneWidget);
  });

  testWidgets('Sign In opens login form', (WidgetTester tester) async {
    await _pumpApp(tester, FakeAuthRepository());

    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome\nback'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });

  testWidgets('Login validates email format', (WidgetTester tester) async {
    await _pumpApp(tester, FakeAuthRepository());

    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign In'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('emailField')), 'bad');
    await tester.enterText(
      find.byKey(const ValueKey('passwordField')),
      'password',
    );
    await tester.tap(find.byKey(const ValueKey('loginButton')));
    await tester.pump();

    expect(find.text('Please enter a valid email address.'), findsOneWidget);
  });

  testWidgets('Login handles missing account', (WidgetTester tester) async {
    await _pumpApp(tester, FakeAuthRepository());

    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign In'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('emailField')),
      'missing@test.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('passwordField')),
      'password',
    );
    await tester.tap(find.byKey(const ValueKey('loginButton')));
    await tester.pumpAndSettle();

    expect(
      find.text('Account not found. Please get started first.'),
      findsOneWidget,
    );
  });

  testWidgets('Login handles invalid password', (WidgetTester tester) async {
    final repository = FakeAuthRepository(
      registeredEmails: {'user@test.com'},
      validPassword: 'correct-password',
    );
    await _pumpApp(tester, repository);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign In'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('emailField')),
      'user@test.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('passwordField')),
      'wrong',
    );
    await tester.tap(find.byKey(const ValueKey('loginButton')));
    await tester.pumpAndSettle();

    expect(find.text('Invalid credentials'), findsOneWidget);
  });

  testWidgets('Login handles unconfirmed email', (WidgetTester tester) async {
    final repository = FakeAuthRepository(
      registeredEmails: {'user@test.com'},
      signInFailure: AuthFailure.emailNotConfirmed(),
    );
    await _pumpApp(tester, repository);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign In'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('emailField')),
      'user@test.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('passwordField')),
      'password',
    );
    await tester.tap(find.byKey(const ValueKey('loginButton')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Please confirm your email before signing in. Check your inbox for the Supabase confirmation link.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Login success opens protected home', (
    WidgetTester tester,
  ) async {
    final repository = FakeAuthRepository(registeredEmails: {'user@test.com'});
    await _pumpApp(tester, repository);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign In'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('emailField')),
      'user@test.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('passwordField')),
      'password',
    );
    await tester.tap(find.byKey(const ValueKey('loginButton')));
    await tester.pumpAndSettle();

    expect(find.text('Hello, Amina'), findsOneWidget);
    expect(find.text('Weekly Diet Plan'), findsOneWidget);
    expect(find.text('Ask AI Nutritionist'), findsOneWidget);
    expect(find.text('Muscle Gain'), findsOneWidget);
  });

  testWidgets('Dashboard refreshes weekly plan', (WidgetTester tester) async {
    final dietPlanService = FakeDietPlanService();
    final repository = FakeAuthRepository(registeredEmails: {'user@test.com'});
    await _pumpApp(
      tester,
      repository,
      dietPlanService: dietPlanService,
    );

    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign In'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('emailField')),
      'user@test.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('passwordField')),
      'password',
    );
    await tester.tap(find.byKey(const ValueKey('loginButton')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Regenerate'));
    await tester.pumpAndSettle();

    expect(dietPlanService.forceRefreshCount, 1);
  });

  testWidgets('Chat screen sends question and renders AI reply', (
    WidgetTester tester,
  ) async {
    final repository = FakeAuthRepository(registeredEmails: {'user@test.com'});
    await _pumpApp(tester, repository);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign In'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('emailField')),
      'user@test.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('passwordField')),
      'password',
    );
    await tester.tap(find.byKey(const ValueKey('loginButton')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ask AI Nutritionist'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'What should I eat?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(find.text('What should I eat?'), findsOneWidget);
    expect(find.text('Choose protein, fiber, and steady carbs.'), findsOneWidget);
  });

  testWidgets('Chat screen handles AI failure gracefully', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: ChatScreen(
          profile: _userProfile,
          llmService: FakeLlmService(throwOnAsk: true),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Can I eat late?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Can I eat late?'), findsOneWidget);
    expect(
      find.text(
        'I could not reach the AI nutritionist right now. Please check your connection and try again.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Goal selection routes to signup', (WidgetTester tester) async {
    await _pumpApp(tester, FakeAuthRepository());
    await _pushGoalRoute(tester);

    await tester.tap(find.text('Muscle Gain'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Create your\naccount'), findsOneWidget);
  });

  testWidgets('Signup validates password length', (WidgetTester tester) async {
    await _pumpApp(tester, FakeAuthRepository());
    await _pushSignupRoute(tester);

    await tester.enterText(
      find.byKey(const ValueKey('signupEmailField')),
      'new@test.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('signupPasswordField')),
      '123',
    );
    await tester.tap(find.byKey(const ValueKey('signupButton')));
    await tester.pump();

    expect(
      find.text('Password must be at least 6 characters.'),
      findsOneWidget,
    );
  });

  testWidgets('Duplicate signup redirects to login with error', (
    WidgetTester tester,
  ) async {
    final repository = FakeAuthRepository(registeredEmails: {'user@test.com'});
    await _pumpApp(tester, repository);
    await _pushSignupRoute(tester);

    await tester.enterText(
      find.byKey(const ValueKey('signupEmailField')),
      'user@test.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('signupPasswordField')),
      'password',
    );
    await tester.tap(find.byKey(const ValueKey('signupButton')));
    await tester.pumpAndSettle();

    expect(find.text('Welcome\nback'), findsOneWidget);
    expect(
      find.text('This email already exists. Please sign in instead.'),
      findsOneWidget,
    );
  });

  testWidgets('Signup success redirects to login with message', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester, FakeAuthRepository());
    await _pushSignupRoute(tester);

    await tester.enterText(
      find.byKey(const ValueKey('signupEmailField')),
      'new@test.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('signupPasswordField')),
      'password',
    );
    await tester.tap(find.byKey(const ValueKey('signupButton')));
    await tester.pumpAndSettle();

    expect(find.text('Welcome\nback'), findsOneWidget);
    expect(
      find.text('Account created. Please sign in to continue.'),
      findsOneWidget,
    );
  });

  testWidgets('Signup shows backend setup error', (WidgetTester tester) async {
    final repository = FakeAuthRepository(
      signupFailure: AuthFailure.backendConfiguration(
        'Supabase setup is incomplete. Please run the profiles auth migration, then try again.',
      ),
    );
    await _pumpApp(tester, repository);
    await _pushSignupRoute(tester);

    await tester.enterText(
      find.byKey(const ValueKey('signupEmailField')),
      'new@test.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('signupPasswordField')),
      'password',
    );
    await tester.tap(find.byKey(const ValueKey('signupButton')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Supabase setup is incomplete. Please run the profiles auth migration, then try again.',
      ),
      findsOneWidget,
    );
  });
}

Future<void> _pumpApp(
  WidgetTester tester,
  AuthRepository repository, {
  ProfileRepository? profileRepository,
  DietPlanService? dietPlanService,
  LlmService? llmService,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    NutriPathApp(
      authRepository: repository,
      profileRepository: profileRepository ?? FakeProfileRepository(),
      dietPlanService: dietPlanService ?? FakeDietPlanService(),
      llmService: llmService ?? FakeLlmService(),
    ),
  );
}

Future<void> _pushGoalRoute(WidgetTester tester) async {
  final context = tester.element(find.text('NutriPath'));
  Navigator.of(context).pushNamed(
    AppRoutes.goal,
    arguments: GoalSelectionArguments(onboardingData: _onboardingData),
  );
  await tester.pumpAndSettle();
}

Future<void> _pushSignupRoute(WidgetTester tester) async {
  final context = tester.element(find.text('NutriPath'));
  Navigator.of(context).pushNamed(
    AppRoutes.signup,
    arguments: const SignupScreenArguments(
      onboardingData: _onboardingData,
      goal: 'Muscle Gain',
    ),
  );
  await tester.pumpAndSettle();
}

const _onboardingData = OnboardingData(
  name: 'Amina',
  age: 24,
  gender: 'Female',
  heightCm: 165,
  weightKg: 60,
  activityLevel: 'Moderate',
  dietaryPreference: 'No Restriction',
  allergies: [],
  healthConditions: ['None'],
);

const _userProfile = UserProfile(
  id: 'user-1',
  email: 'amina@test.com',
  name: 'Amina Khan',
  age: 24,
  gender: 'Female',
  heightCm: 165,
  weightKg: 60,
  activityLevel: 'Moderate',
  dietaryPreference: 'No Restriction',
  allergies: [],
  healthConditions: ['None'],
  goal: 'Muscle Gain',
);

WeeklyDietPlan _samplePlan([String prefix = 'Balanced']) {
  const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  return WeeklyDietPlan(
    week: days.map((day) {
      return DietDayPlan(
        day: day,
        breakfast: DietMeal(
          name: '$prefix breakfast',
          calories: 420,
          description: 'Balanced breakfast for steady energy.',
        ),
        lunch: DietMeal(
          name: '$prefix lunch',
          calories: 620,
          description: 'Protein-rich lunch with vegetables.',
        ),
        dinner: DietMeal(
          name: '$prefix dinner',
          calories: 580,
          description: 'Simple dinner aligned with your goal.',
        ),
        snacks: DietMeal(
          name: '$prefix snack',
          calories: 260,
          description: 'Light snack for hunger control.',
        ),
      );
    }).toList(),
  );
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({this.profile = _userProfile});

  final UserProfile profile;

  @override
  Future<UserProfile> fetchCurrentProfile() async {
    return profile;
  }
}

class FakeDietPlanService implements DietPlanService {
  FakeDietPlanService({DietPlanResult? result})
    : result = result ?? DietPlanResult(plan: _samplePlan());

  final DietPlanResult result;
  int forceRefreshCount = 0;

  @override
  Future<DietPlanResult> getWeeklyPlan(
    UserProfile profile, {
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) forceRefreshCount += 1;
    return result;
  }
}

class FakeLlmService implements LlmService {
  FakeLlmService({this.isConfigured = true, this.throwOnAsk = false});

  @override
  final bool isConfigured;

  final bool throwOnAsk;

  @override
  String get cacheKeySegment => 'fake-model';

  @override
  Future<String> askNutritionQuestion(
    UserProfile profile,
    String query,
    List<ChatMessage> history,
  ) async {
    if (throwOnAsk) throw const LlmException('No answer');
    return 'Choose protein, fiber, and steady carbs.';
  }

  @override
  Future<WeeklyDietPlan> generateDietPlan(UserProfile profile) async {
    return _samplePlan('Generated');
  }
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    Set<String>? registeredEmails,
    this.validPassword = 'password',
    this.signInFailure,
    this.signupFailure,
  }) : registeredEmails = registeredEmails ?? <String>{};

  final Set<String> registeredEmails;
  final String validPassword;
  final AuthFailure? signInFailure;
  final AuthFailure? signupFailure;
  bool _isAuthenticated = false;

  @override
  Session? get currentSession => null;

  @override
  bool get isAuthenticated => _isAuthenticated;

  @override
  Stream<AuthState> get authStateChanges => const Stream<AuthState>.empty();

  @override
  Future<bool> emailRegistered(String email) async {
    return registeredEmails.contains(email.trim().toLowerCase());
  }

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    if (!registeredEmails.contains(normalizedEmail)) {
      return AuthResult.failure(AuthFailure.userNotFound());
    }

    if (signInFailure != null) {
      return AuthResult.failure(signInFailure!);
    }

    if (password != validPassword) {
      return AuthResult.failure(AuthFailure.invalidPassword());
    }

    _isAuthenticated = true;
    return const AuthResult.success();
  }

  @override
  Future<AuthResult> signUp({
    required SignupProfile profile,
    required String password,
  }) async {
    if (signupFailure != null) {
      return AuthResult.failure(signupFailure!);
    }

    final normalizedEmail = profile.email.trim().toLowerCase();

    if (registeredEmails.contains(normalizedEmail)) {
      return AuthResult.failure(AuthFailure.emailAlreadyExists());
    }

    registeredEmails.add(normalizedEmail);
    return const AuthResult.success();
  }

  @override
  Future<void> signOut() async {
    _isAuthenticated = false;
  }
}
