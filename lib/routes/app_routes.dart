import 'package:flutter/material.dart';

import '../models/onboarding_data.dart';
import '../models/user_profile.dart';
import '../presentation/screens/chat_screen.dart';
import '../presentation/screens/goal_selection_screen.dart';
import '../presentation/screens/home_screen.dart';
import '../presentation/screens/landing_screen.dart';
import '../presentation/screens/login_screen.dart';
import '../presentation/screens/onboarding_screen.dart';
import '../presentation/screens/signup_screen.dart';
import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';
import '../services/diet_service.dart';
import '../services/llm_service.dart';

class AppRoutes {
  AppRoutes(
    this.authRepository, {
    required this.profileRepository,
    required this.dietPlanService,
    required this.llmService,
  });

  static const String landing = '/';
  static const String onboarding = '/onboarding';
  static const String goal = '/goal';
  static const String signup = '/signup';
  static const String login = '/login';
  static const String home = '/home';
  static const String chat = '/chat';

  final AuthRepository authRepository;
  final ProfileRepository profileRepository;
  final DietPlanService dietPlanService;
  final LlmService llmService;

  Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case landing:
        return _route(settings, const LandingScreen());
      case onboarding:
        return _route(settings, const OnboardingScreen());
      case goal:
        final args = settings.arguments;
        if (args is GoalSelectionArguments) {
          return _route(
            settings,
            GoalSelectionScreen(onboardingData: args.onboardingData),
          );
        }
        return _route(settings, const OnboardingScreen());
      case signup:
        final args = settings.arguments;
        if (args is SignupScreenArguments) {
          return _route(
            settings,
            SignupScreen(
              authRepository: authRepository,
              onboardingData: args.onboardingData,
              goal: args.goal,
            ),
          );
        }
        return _route(settings, const OnboardingScreen());
      case login:
        final args = settings.arguments;
        return _route(
          settings,
          LoginScreen(
            authRepository: authRepository,
            initialError: args is LoginScreenArguments
                ? args.initialError
                : null,
            initialMessage: args is LoginScreenArguments
                ? args.initialMessage
                : null,
          ),
        );
      case home:
        if (!authRepository.isAuthenticated) {
          return _route(
            settings,
            LoginScreen(
              authRepository: authRepository,
              initialError: 'Please sign in to continue.',
            ),
          );
        }
        return _route(
          settings,
          HomeScreen(
            authRepository: authRepository,
            profileRepository: profileRepository,
            dietPlanService: dietPlanService,
          ),
        );
      case chat:
        if (!authRepository.isAuthenticated) {
          return _route(
            settings,
            LoginScreen(
              authRepository: authRepository,
              initialError: 'Please sign in to continue.',
            ),
          );
        }
        final args = settings.arguments;
        if (args is ChatScreenArguments) {
          return _route(
            settings,
            ChatScreen(profile: args.profile, llmService: llmService),
          );
        }
        return _route(
          settings,
          HomeScreen(
            authRepository: authRepository,
            profileRepository: profileRepository,
            dietPlanService: dietPlanService,
          ),
        );
      default:
        return _route(settings, const LandingScreen());
    }
  }

  PageRouteBuilder<dynamic> _route(RouteSettings settings, Widget screen) {
    return PageRouteBuilder<dynamic>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, animation, secondaryAnimation) => screen,
      transitionsBuilder: (_, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        final slideAnimation =
            Tween<Offset>(
              begin: const Offset(0.06, 0),
              end: Offset.zero,
            ).animate(curvedAnimation);

        return FadeTransition(
          opacity: curvedAnimation,
          child: SlideTransition(position: slideAnimation, child: child),
        );
      },
    );
  }
}

class GoalSelectionArguments {
  const GoalSelectionArguments({required this.onboardingData});

  final OnboardingData onboardingData;
}

class SignupScreenArguments {
  const SignupScreenArguments({
    required this.onboardingData,
    required this.goal,
  });

  final OnboardingData onboardingData;
  final String goal;
}

class LoginScreenArguments {
  const LoginScreenArguments({this.initialError, this.initialMessage});

  final String? initialError;
  final String? initialMessage;
}

class ChatScreenArguments {
  const ChatScreenArguments({required this.profile});

  final UserProfile profile;
}
