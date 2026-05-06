import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'repositories/auth_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/supabase_auth_repository.dart';
import 'repositories/supabase_profile_repository.dart';
import 'routes/app_routes.dart';
import 'services/diet_service.dart';
import 'services/llm_service.dart';
import 'services/supabase_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  await SupabaseService.initializeFromEnv();
  runApp(
    NutriPathApp(
      authRepository: SupabaseAuthRepository(Supabase.instance.client),
    ),
  );
}

class NutriPathApp extends StatelessWidget {
  const NutriPathApp({
    super.key,
    this.authRepository,
    this.profileRepository,
    this.dietPlanService,
    this.llmService,
    this.initialRoute = AppRoutes.landing,
  });

  final AuthRepository? authRepository;
  final ProfileRepository? profileRepository;
  final DietPlanService? dietPlanService;
  final LlmService? llmService;
  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    final repository =
        authRepository ?? SupabaseAuthRepository(Supabase.instance.client);
    final resolvedLlmService = llmService ?? GroqLlmService.fromEnv();
    final resolvedDietPlanService =
        dietPlanService ?? DietService(llmService: resolvedLlmService);

    return MaterialApp(
      title: 'NutriPath',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: initialRoute,
      onGenerateRoute: AppRoutes(
        repository,
        profileRepository:
            profileRepository ??
            SupabaseProfileRepository(Supabase.instance.client),
        dietPlanService: resolvedDietPlanService,
        llmService: resolvedLlmService,
      ).onGenerateRoute,
    );
  }
}
