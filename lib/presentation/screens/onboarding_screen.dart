import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/onboarding_data.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../widgets/animated_input_shell.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 5;

  // ── Step 1: Basic Info ──
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  String? _selectedGender;

  // ── Step 2: Body Metrics ──
  final TextEditingController _heightCmController = TextEditingController();
  final TextEditingController _heightFtController = TextEditingController();
  final TextEditingController _heightInController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  bool _isUpdatingHeight = false; // prevents conversion loops
  bool _heightInCm = true; // toggle between cm and ft/in tab

  // ── Step 3: Activity Level ──
  String? _selectedActivity;

  // ── Step 4: Dietary Preferences ──
  String? _selectedDiet;
  final List<String> _selectedAllergies = [];

  // ── Step 5: Health Conditions ──
  final List<String> _selectedConditions = [];

  // ── Options Data ──
  final List<Map<String, dynamic>> _genderOptions = [
    {'label': 'Male', 'icon': Icons.male_rounded},
    {'label': 'Female', 'icon': Icons.female_rounded},
    {'label': 'Other', 'icon': Icons.transgender_rounded},
  ];

  final List<Map<String, dynamic>> _activityOptions = [
    {
      'label': 'Sedentary',
      'subtitle': 'Little or no exercise',
      'icon': Icons.weekend_rounded,
    },
    {
      'label': 'Light',
      'subtitle': 'Exercise 1-3 days/week',
      'icon': Icons.directions_walk_rounded,
    },
    {
      'label': 'Moderate',
      'subtitle': 'Exercise 3-5 days/week',
      'icon': Icons.directions_run_rounded,
    },
    {
      'label': 'Active',
      'subtitle': 'Exercise 6-7 days/week',
      'icon': Icons.fitness_center_rounded,
    },
    {
      'label': 'Very Active',
      'subtitle': 'Intense daily exercise',
      'icon': Icons.sports_gymnastics_rounded,
    },
  ];

  final List<Map<String, dynamic>> _dietOptions = [
    {'label': 'No Restriction', 'icon': Icons.restaurant_rounded},
    {'label': 'Vegetarian', 'icon': Icons.eco_rounded},
    {'label': 'Vegan', 'icon': Icons.grass_rounded},
    {'label': 'Pescatarian', 'icon': Icons.set_meal_rounded},
    {'label': 'Halal', 'icon': Icons.verified_rounded},
    {'label': 'Keto', 'icon': Icons.local_fire_department_rounded},
  ];

  final List<String> _allergyOptions = [
    'Gluten',
    'Dairy',
    'Nuts',
    'Eggs',
    'Soy',
    'Shellfish',
    'Fish',
    'Wheat',
  ];

  final List<Map<String, dynamic>> _healthOptions = [
    {'label': 'None', 'icon': Icons.check_circle_outline_rounded},
    {'label': 'Diabetes', 'icon': Icons.bloodtype_rounded},
    {'label': 'Hypertension', 'icon': Icons.monitor_heart_rounded},
    {'label': 'Heart Disease', 'icon': Icons.favorite_rounded},
    {'label': 'Thyroid Disorder', 'icon': Icons.science_rounded},
    {'label': 'PCOS', 'icon': Icons.female_rounded},
    {'label': 'Cholesterol', 'icon': Icons.water_drop_rounded},
    {'label': 'Anemia', 'icon': Icons.opacity_rounded},
  ];

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );
    _fadeController.forward();

    // Live height conversions
    _heightCmController.addListener(_onCmChanged);
    _heightFtController.addListener(_onFtInChanged);
    _heightInController.addListener(_onFtInChanged);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _ageController.dispose();
    _heightCmController.dispose();
    _heightFtController.dispose();
    _heightInController.dispose();
    _weightController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  // ── Height conversion logic ──
  void _onCmChanged() {
    if (_isUpdatingHeight) return;
    _isUpdatingHeight = true;

    final cm = double.tryParse(_heightCmController.text);
    if (cm != null && cm > 0) {
      final totalInches = cm / 2.54;
      final ft = totalInches ~/ 12;
      final inches = (totalInches % 12).round();
      // If rounding gives 12 inches, bump to next foot
      if (inches == 12) {
        _heightFtController.text = '${ft + 1}';
        _heightInController.text = '0';
      } else {
        _heightFtController.text = '$ft';
        _heightInController.text = '$inches';
      }
    } else {
      _heightFtController.text = '';
      _heightInController.text = '';
    }

    _isUpdatingHeight = false;
    setState(() {});
  }

  void _onFtInChanged() {
    if (_isUpdatingHeight) return;
    _isUpdatingHeight = true;

    final ft = int.tryParse(_heightFtController.text) ?? 0;
    final inches = int.tryParse(_heightInController.text) ?? 0;

    if (ft > 0 || inches > 0) {
      final totalInches = ft * 12 + inches;
      final cm = totalInches * 2.54;
      _heightCmController.text = cm.toStringAsFixed(1);
    } else {
      _heightCmController.text = '';
    }

    _isUpdatingHeight = false;
    setState(() {});
  }

  // ── Validation ──
  bool get _isScreen1Valid =>
      _nameController.text.trim().isNotEmpty &&
      _ageController.text.trim().isNotEmpty &&
      _selectedGender != null;

  bool get _isScreen2Valid =>
      _heightCmController.text.trim().isNotEmpty &&
      _weightController.text.trim().isNotEmpty;

  bool get _isScreen3Valid => _selectedActivity != null;

  bool get _isScreen4Valid => _selectedDiet != null;

  bool get _isScreen5Valid => _selectedConditions.isNotEmpty;

  void _nextPage() {
    // Validate screens 1 & 2
    if (_currentPage == 0 && !_isScreen1Valid) {
      _showValidationError(
        'Please fill in your name, age, and select a gender.',
      );
      return;
    }
    if (_currentPage == 1 && !_isScreen2Valid) {
      _showValidationError('Please fill in your height and weight.');
      return;
    }
    if (_currentPage == 2 && !_isScreen3Valid) {
      _showValidationError('Please select your activity level.');
      return;
    }
    if (_currentPage == 3 && !_isScreen4Valid) {
      _showValidationError('Please select your dietary preference.');
      return;
    }
    if (_currentPage == 4 && !_isScreen5Valid) {
      _showValidationError(
        'Please select any health conditions, or choose None.',
      );
      return;
    }

    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _onComplete();
    }
  }

  void _showValidationError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _onComplete() {
    final age = int.tryParse(_ageController.text.trim());
    final heightCm = double.tryParse(_heightCmController.text.trim());
    final weightKg = double.tryParse(_weightController.text.trim());

    if (age == null || heightCm == null || weightKg == null) {
      _showValidationError(
        'Please enter valid age, height, and weight values.',
      );
      return;
    }

    final onboardingData = OnboardingData(
      name: _nameController.text.trim(),
      age: age,
      gender: _selectedGender!,
      heightCm: heightCm,
      weightKg: weightKg,
      activityLevel: _selectedActivity!,
      dietaryPreference: _selectedDiet!,
      allergies: List.unmodifiable(_selectedAllergies),
      healthConditions: List.unmodifiable(_selectedConditions),
    );

    Navigator.of(context).pushReplacementNamed(
      AppRoutes.goal,
      arguments: GoalSelectionArguments(onboardingData: onboardingData),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            children: [
              _buildTopBar(),
              _buildProgressBar(),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  children: [
                    _buildBasicInfoPage(),
                    _buildBodyMetricsPage(),
                    _buildActivityPage(),
                    _buildDietaryPage(),
                    _buildHealthPage(),
                  ],
                ),
              ),
              _buildBottomNav(),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  TOP BAR
  // ═══════════════════════════════════════════
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          if (_currentPage > 0)
            GestureDetector(
              onTap: _previousPage,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
              ),
            )
          else
            const SizedBox(width: 38),
          const Spacer(),
          Text(
            'Step ${_currentPage + 1} of $_totalPages',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          const SizedBox(width: 38),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  PROGRESS BAR
  // ═══════════════════════════════════════════
  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      child: Row(
        children: List.generate(_totalPages, (index) {
          final isActive = index <= _currentPage;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
              height: 4,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: isActive ? AppColors.primary : AppColors.divider,
              ),
            ),
          );
        }),
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  PAGE HEADER
  // ═══════════════════════════════════════════
  Widget _buildPageHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
            child: Icon(icon, color: AppColors.primary, size: 28),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  PAGE 1 — BASIC INFO
  // ═══════════════════════════════════════════
  Widget _buildBasicInfoPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPageHeader(
            icon: Icons.person_outline_rounded,
            title: 'Let\'s get to\nknow you',
            subtitle:
                'Tell us a bit about yourself so we can personalize your nutrition plan.',
          ),
          const SizedBox(height: 24),

          // Name
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _buildTextField(
              controller: _nameController,
              label: 'Full Name',
              hint: 'Enter your name',
              icon: Icons.person_rounded,
              textInputType: TextInputType.name,
            ),
          ),
          const SizedBox(height: 16),

          // Age
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _buildTextField(
              controller: _ageController,
              label: 'Age',
              hint: 'Enter your age',
              icon: Icons.cake_rounded,
              textInputType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
          ),
          const SizedBox(height: 24),

          // Gender
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Gender',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: _genderOptions.map((option) {
                    final isSelected = _selectedGender == option['label'];
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _selectedGender = option['label']);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.08)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.divider,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                option['icon'] as IconData,
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                                size: 28,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                option['label'] as String,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  PAGE 2 — BODY METRICS
  // ═══════════════════════════════════════════
  Widget _buildBodyMetricsPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPageHeader(
            icon: Icons.straighten_rounded,
            title: 'Body Metrics',
            subtitle:
                'Your height and weight help us calculate your BMI and daily caloric needs.',
          ),
          const SizedBox(height: 24),

          // ── Height with tab toggle ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Label + unit toggle
                Row(
                  children: [
                    const Text(
                      'Height',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          _buildUnitTab('cm', _heightInCm, () {
                            setState(() => _heightInCm = true);
                          }),
                          _buildUnitTab('ft / in', !_heightInCm, () {
                            setState(() => _heightInCm = false);
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Active input
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeInOut,
                  switchOutCurve: Curves.easeInOut,
                  child: _heightInCm
                      ? _buildHeightCmInput()
                      : _buildHeightFtInInput(),
                ),

                // Conversion badge
                if (_heightCmController.text.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildConversionBadge(),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Weight ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _buildTextField(
              controller: _weightController,
              label: 'Weight (kg)',
              hint: 'e.g., 65',
              icon: Icons.monitor_weight_outlined,
              textInputType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // ── BMI Preview ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _buildBmiPreview(),
          ),
        ],
      ),
    );
  }

  Widget _buildConversionBadge() {
    final cm = double.tryParse(_heightCmController.text);
    if (cm == null || cm <= 0) return const SizedBox.shrink();

    final totalInches = cm / 2.54;
    final ft = totalInches ~/ 12;
    final inches = (totalInches % 12).round();
    final displayIn = inches == 12 ? 0 : inches;
    final displayFt = inches == 12 ? ft + 1 : ft;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.swap_horiz_rounded,
            color: AppColors.primary,
            size: 20,
          ),
          const SizedBox(width: 10),
          Text(
            '${cm.toStringAsFixed(1)} cm  =  $displayFt\' $displayIn"',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnitTab(String label, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isActive ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildHeightCmInput() {
    return _AnimatedOnboardingTextField(
      key: const ValueKey('cm'),
      controller: _heightCmController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
      ],
      onChanged: (_) => setState(() {}),
      hint: 'e.g., 170',
      icon: Icons.height_rounded,
      suffixText: 'cm',
    );
  }

  Widget _buildHeightFtInInput() {
    return Row(
      key: const ValueKey('ftin'),
      children: [
        // Feet
        Expanded(
          child: _AnimatedOnboardingTextField(
            controller: _heightFtController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            hint: 'Feet',
            icon: Icons.straighten_rounded,
            suffixText: 'ft',
          ),
        ),
        const SizedBox(width: 12),
        // Inches
        Expanded(
          child: _AnimatedOnboardingTextField(
            controller: _heightInController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            hint: 'Inches',
            icon: Icons.straighten_rounded,
            suffixText: 'in',
          ),
        ),
      ],
    );
  }

  Widget _buildBmiPreview() {
    final height = double.tryParse(_heightCmController.text) ?? 0;
    final weight = double.tryParse(_weightController.text) ?? 0;

    if (height <= 0 || weight <= 0) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.secondary.withValues(alpha: 0.15),
              AppColors.primary.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
        ),
        child: const Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
            SizedBox(width: 12),
            Text(
              'Enter height & weight to see your BMI',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
          ],
        ),
      );
    }

    final heightM = height / 100;
    final bmi = weight / (heightM * heightM);
    String category = '';
    Color bmiColor = AppColors.textSecondary;

    if (bmi < 18.5) {
      category = 'Underweight';
      bmiColor = Colors.amber.shade700;
    } else if (bmi < 25) {
      category = 'Normal';
      bmiColor = AppColors.success;
    } else if (bmi < 30) {
      category = 'Overweight';
      bmiColor = AppColors.accent;
    } else {
      category = 'Obese';
      bmiColor = AppColors.error;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.secondary.withValues(alpha: 0.15),
            AppColors.primary.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: bmiColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.speed_rounded, color: bmiColor, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your BMI',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  bmi.toStringAsFixed(1),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: bmiColor,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: bmiColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              category,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: bmiColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  PAGE 3 — ACTIVITY LEVEL
  // ═══════════════════════════════════════════
  Widget _buildActivityPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPageHeader(
            icon: Icons.directions_run_rounded,
            title: 'Activity Level',
            subtitle:
                'How active are you on a daily basis? This adjusts your calorie targets.',
          ),
          const SizedBox(height: 20),
          ..._activityOptions.map((option) {
            final isSelected = _selectedActivity == option['label'];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
              child: GestureDetector(
                onTap: () {
                  setState(() => _selectedActivity = option['label']);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.divider,
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : [],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withValues(alpha: 0.12)
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          option['icon'] as IconData,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              option['label'] as String,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              option['subtitle'] as String,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? AppColors.primary
                              : Colors.transparent,
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textLight,
                            width: 2,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  PAGE 4 — DIETARY PREFERENCES
  // ═══════════════════════════════════════════
  Widget _buildDietaryPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPageHeader(
            icon: Icons.restaurant_menu_rounded,
            title: 'Dietary\nPreference',
            subtitle:
                'Choose your diet type and let us know about food allergies.',
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.0,
              ),
              itemCount: _dietOptions.length,
              itemBuilder: (context, index) {
                final option = _dietOptions[index];
                final isSelected = _selectedDiet == option['label'];
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedDiet = option['label']);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary.withValues(alpha: 0.08)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.divider,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          option['icon'] as IconData,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          size: 28,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          option['label'] as String,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 28),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Food Allergies',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Select all that apply',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _allergyOptions.map((allergy) {
                    final isSelected = _selectedAllergies.contains(allergy);
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedAllergies.remove(allergy);
                          } else {
                            _selectedAllergies.add(allergy);
                          }
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.accent.withValues(alpha: 0.1)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.accent
                                : AppColors.divider,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Text(
                          allergy,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: isSelected
                                ? AppColors.accent
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  PAGE 5 — HEALTH CONDITIONS
  // ═══════════════════════════════════════════
  Widget _buildHealthPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPageHeader(
            icon: Icons.health_and_safety_rounded,
            title: 'Health\nConditions',
            subtitle:
                'Any existing conditions? This helps us avoid risky food recommendations.',
          ),
          const SizedBox(height: 20),
          ..._healthOptions.map((option) {
            final isSelected = _selectedConditions.contains(option['label']);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    final label = option['label'] as String;
                    if (label == 'None') {
                      _selectedConditions.clear();
                      _selectedConditions.add('None');
                    } else {
                      _selectedConditions.remove('None');
                      if (isSelected) {
                        _selectedConditions.remove(label);
                      } else {
                        _selectedConditions.add(label);
                      }
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.divider,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withValues(alpha: 0.12)
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          option['icon'] as IconData,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          option['label'] as String,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          color: isSelected
                              ? AppColors.primary
                              : Colors.transparent,
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textLight,
                            width: 2,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  BOTTOM NAVIGATION
  // ═══════════════════════════════════════════
  Widget _buildBottomNav() {
    final bool isLastPage = _currentPage == _totalPages - 1;

    final bool isFormValid = switch (_currentPage) {
      0 => _isScreen1Valid,
      1 => _isScreen2Valid,
      2 => _isScreen3Valid,
      3 => _isScreen4Valid,
      4 => _isScreen5Valid,
      _ => true,
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          child: ElevatedButton(
            onPressed: _nextPage,
            style: ElevatedButton.styleFrom(
              backgroundColor: isLastPage
                  ? AppColors.accent
                  : isFormValid
                  ? AppColors.primary
                  : AppColors.primary.withValues(alpha: 0.4),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isLastPage ? 'Complete Profile' : 'Continue',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isLastPage
                      ? Icons.check_circle_rounded
                      : Icons.arrow_forward_rounded,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════
  //  REUSABLE TEXT FIELD
  // ═══════════════════════════════════════════
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? textInputType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return _AnimatedOnboardingTextField(
      controller: controller,
      label: label,
      hint: hint,
      icon: icon,
      keyboardType: textInputType,
      inputFormatters: inputFormatters,
      onChanged: (_) => setState(() {}),
    );
  }
}

class _AnimatedOnboardingTextField extends StatefulWidget {
  const _AnimatedOnboardingTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.label,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.suffixText,
  });

  final TextEditingController controller;
  final String? label;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final String? suffixText;

  @override
  State<_AnimatedOnboardingTextField> createState() =>
      _AnimatedOnboardingTextFieldState();
}

class _AnimatedOnboardingTextFieldState
    extends State<_AnimatedOnboardingTextField> {
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final input = AnimatedInputShell(
      isFocused: _focusNode.hasFocus,
      child: TextField(
        controller: widget.controller,
        focusNode: _focusNode,
        keyboardType: widget.keyboardType,
        inputFormatters: widget.inputFormatters,
        onChanged: widget.onChanged,
        style: const TextStyle(
          fontSize: 16,
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: widget.hint,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 18,
          ),
          prefixIcon: Container(
            margin: const EdgeInsets.only(left: 12, right: 8),
            child: Icon(widget.icon, color: AppColors.primary, size: 22),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 48,
            minHeight: 48,
          ),
          suffixText: widget.suffixText,
          suffixStyle: const TextStyle(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );

    final label = widget.label;
    if (label == null) return input;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        input,
      ],
    );
  }
}
