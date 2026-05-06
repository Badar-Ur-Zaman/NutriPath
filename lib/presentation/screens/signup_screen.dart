import 'package:flutter/material.dart';

import '../../models/auth_failure.dart';
import '../../models/onboarding_data.dart';
import '../../models/signup_profile.dart';
import '../../repositories/auth_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/input_validator.dart';
import '../../theme/app_colors.dart';
import '../widgets/auth_status_banner.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/rotating_loading_icon.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({
    super.key,
    required this.authRepository,
    required this.onboardingData,
    required this.goal,
  });

  final AuthRepository authRepository;
  final OnboardingData onboardingData;
  final String goal;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    final emailError = InputValidator.email(_emailController.text);
    final passwordError = InputValidator.signupPassword(
      _passwordController.text,
    );

    if (emailError != null || passwordError != null) {
      setState(() => _errorMessage = emailError ?? passwordError);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final profile = SignupProfile(
      email: _emailController.text.trim(),
      onboardingData: widget.onboardingData,
      goal: widget.goal,
    );

    final result = await widget.authRepository.signUp(
      profile: profile,
      password: _passwordController.text,
    );

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (result.isSuccess) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.login,
        (_) => false,
        arguments: const LoginScreenArguments(
          initialMessage: 'Account created. Please sign in to continue.',
        ),
      );
      return;
    }

    final failure = result.failure!;
    if (failure.code == AuthFailureCode.emailAlreadyExists) {
      Navigator.of(context).pushReplacementNamed(
        AppRoutes.login,
        arguments: LoginScreenArguments(initialError: failure.message),
      );
      return;
    }

    setState(() => _errorMessage = failure.message);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  MediaQuery.of(context).size.height -
                  MediaQuery.of(context).padding.top -
                  MediaQuery.of(context).padding.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 48),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.1),
                        AppColors.secondary.withValues(alpha: 0.2),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.person_add_alt_1_rounded,
                    color: AppColors.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Create your\naccount',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Secure your ${widget.goal.toLowerCase()} plan with email and password.',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
                if (_errorMessage != null) ...[
                  AuthStatusBanner(message: _errorMessage!),
                  const SizedBox(height: 18),
                ],
                AuthTextField(
                  key: const ValueKey('signupEmailField'),
                  controller: _emailController,
                  label: 'Email',
                  hint: 'Enter your email',
                  icon: Icons.email_rounded,
                  keyboardType: TextInputType.emailAddress,
                  enabled: !_isLoading,
                ),
                const SizedBox(height: 18),
                AuthTextField(
                  key: const ValueKey('signupPasswordField'),
                  controller: _passwordController,
                  label: 'Password',
                  hint: 'Create a password',
                  icon: Icons.lock_rounded,
                  obscureText: true,
                  enabled: !_isLoading,
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    key: const ValueKey('signupButton'),
                    onPressed: _isLoading ? null : _createAccount,
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: RotatingLoadingIcon(
                              size: 22,
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Create Account'),
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: TextButton(
                    onPressed: _isLoading
                        ? null
                        : () => Navigator.of(
                            context,
                          ).pushReplacementNamed(AppRoutes.login),
                    child: const Text('Already have an account? Sign In'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
