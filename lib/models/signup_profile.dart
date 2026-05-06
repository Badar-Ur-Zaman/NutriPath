import 'onboarding_data.dart';

class SignupProfile {
  const SignupProfile({
    required this.email,
    required this.onboardingData,
    required this.goal,
  });

  final String email;
  final OnboardingData onboardingData;
  final String goal;

  Map<String, dynamic> toMetadata() {
    return {...onboardingData.toJson(), 'email': email, 'goal': goal};
  }
}
