class OnboardingData {
  const OnboardingData({
    required this.name,
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.weightKg,
    required this.activityLevel,
    required this.dietaryPreference,
    required this.allergies,
    required this.healthConditions,
  });

  final String name;
  final int age;
  final String gender;
  final double heightCm;
  final double weightKg;
  final String activityLevel;
  final String dietaryPreference;
  final List<String> allergies;
  final List<String> healthConditions;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'age': age,
      'gender': gender,
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'activity_level': activityLevel,
      'dietary_preference': dietaryPreference,
      'allergies': allergies,
      'health_conditions': healthConditions,
    };
  }
}
