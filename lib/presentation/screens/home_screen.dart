import 'package:flutter/material.dart';

import '../../models/diet_plan.dart';
import '../../models/user_profile.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/profile_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/diet_service.dart';
import '../../theme/app_colors.dart';
import '../widgets/rotating_loading_icon.dart';
import '../widgets/staggered_reveal.dart';

const String _aiNutritionistHeroTag = 'ai-nutritionist-hero';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.authRepository,
    required this.profileRepository,
    required this.dietPlanService,
  });

  final AuthRepository authRepository;
  final ProfileRepository profileRepository;
  final DietPlanService dietPlanService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  UserProfile? _profile;
  DietPlanResult? _dietPlanResult;
  bool _isLoadingProfile = true;
  bool _isLoadingPlan = false;
  bool _isRefreshingPlan = false;
  String? _profileError;
  int _expandedDayIndex = DateTime.now().weekday - 1;
  late final AnimationController _dashboardRevealController;
  late final AnimationController _planRevealController;

  @override
  void initState() {
    super.initState();
    _dashboardRevealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
    _planRevealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _loadDashboard();
  }

  @override
  void dispose() {
    _dashboardRevealController.dispose();
    _planRevealController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoadingProfile = true;
      _profileError = null;
      _dietPlanResult = null;
    });

    try {
      final profile = await widget.profileRepository.fetchCurrentProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _isLoadingProfile = false;
        _expandedDayIndex = DateTime.now().weekday - 1;
      });
      _dashboardRevealController.forward(from: 0);
      await _loadDietPlan(profile);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingProfile = false;
        _profileError =
            'We could not load your nutrition profile. Please try again.';
      });
    }
  }

  Future<void> _loadDietPlan(
    UserProfile profile, {
    bool forceRefresh = false,
  }) async {
    setState(() {
      _isLoadingPlan = !forceRefresh && _dietPlanResult == null;
      _isRefreshingPlan = forceRefresh;
    });
    if (forceRefresh || _dietPlanResult == null) {
      _planRevealController.reset();
    }

    final result = await widget.dietPlanService.getWeeklyPlan(
      profile,
      forceRefresh: forceRefresh,
    );

    if (!mounted) return;
    setState(() {
      _dietPlanResult = result;
      _isLoadingPlan = false;
      _isRefreshingPlan = false;
    });
    _planRevealController.forward(from: 0);
  }

  Future<void> _signOut() async {
    await widget.authRepository.signOut();

    if (!mounted) return;

    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.landing, (_) => false);
  }

  void _openChat() {
    final profile = _profile;
    if (profile == null) return;

    Navigator.of(context).pushNamed(
      AppRoutes.chat,
      arguments: ChatScreenArguments(profile: profile),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingProfile) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: _DashboardLoader()),
      );
    }

    if (_profileError != null || _profile == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: _DashboardError(
            message: _profileError ?? 'Your profile is unavailable.',
            onRetry: _loadDashboard,
            onSignOut: _signOut,
          ),
        ),
      );
    }

    final profile = _profile!;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _loadDietPlan(profile, forceRefresh: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DashboardHeader(profile: profile, onSignOut: _signOut),
                const SizedBox(height: 18),
                StaggeredReveal(
                  animation: _dashboardRevealController,
                  index: 0,
                  totalItems: 10,
                  child: _SummaryCards(profile: profile),
                ),
                const SizedBox(height: 18),
                StaggeredReveal(
                  animation: _dashboardRevealController,
                  index: 1,
                  totalItems: 10,
                  child: _AskAiCard(onTap: _openChat),
                ),
                const SizedBox(height: 24),
                _WeeklyPlanSection(
                  result: _dietPlanResult,
                  isLoading: _isLoadingPlan,
                  isRefreshing: _isRefreshingPlan,
                  expandedDayIndex: _expandedDayIndex,
                  onRefresh: () => _loadDietPlan(profile, forceRefresh: true),
                  revealAnimation: _planRevealController,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.profile, required this.onSignOut});

  final UserProfile profile;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, ${profile.firstName}',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InfoChip(
                    icon: Icons.flag_rounded,
                    label: profile.goal,
                    color: AppColors.primary,
                  ),
                  _InfoChip(
                    icon: Icons.local_fire_department_rounded,
                    label: '${profile.estimatedDailyCalories} kcal/day',
                    color: AppColors.accent,
                  ),
                ],
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          onPressed: onSignOut,
          icon: const Icon(Icons.logout_rounded),
          tooltip: 'Sign out',
          style: IconButton.styleFrom(
            foregroundColor: AppColors.textPrimary,
            backgroundColor: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _SummaryCards extends StatelessWidget {
  const _SummaryCards({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MetricCard(
            icon: Icons.directions_run_rounded,
            label: 'Activity',
            value: profile.activityLevel,
            color: const Color(0xFF42A5F5),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _MetricCard(
            icon: Icons.restaurant_menu_rounded,
            label: 'Diet',
            value: profile.dietaryPreference,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 14),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _AskAiCard extends StatelessWidget {
  const _AskAiCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Hero(
              tag: _aiNutritionistHeroTag,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.psychology_alt_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ask AI Nutritionist',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Get meal swaps, grocery ideas, and goal-aware advice.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward_rounded,
              color: Colors.white,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyPlanSection extends StatelessWidget {
  const _WeeklyPlanSection({
    required this.result,
    required this.isLoading,
    required this.isRefreshing,
    required this.expandedDayIndex,
    required this.onRefresh,
    required this.revealAnimation,
  });

  final DietPlanResult? result;
  final bool isLoading;
  final bool isRefreshing;
  final int expandedDayIndex;
  final VoidCallback onRefresh;
  final Animation<double> revealAnimation;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Weekly Diet Plan',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            TextButton.icon(
              onPressed: isRefreshing ? null : onRefresh,
              icon: isRefreshing
                  ? const RotatingLoadingIcon(size: 16, strokeWidth: 2)
                  : const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Regenerate'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (isLoading) const _PlanLoadingCard(),
        if (!isLoading && result != null) ...[
          if (result!.isFallback || result!.fromCache) ...[
            StaggeredReveal(
              animation: revealAnimation,
              index: 2,
              totalItems: result!.plan.week.length + 3,
              child: _PlanStatusBanner(result: result!),
            ),
            const SizedBox(height: 12),
          ],
          ...List.generate(result!.plan.week.length, (index) {
            return StaggeredReveal(
              animation: revealAnimation,
              index: index + 3,
              totalItems: result!.plan.week.length + 3,
              child: _DayPlanCard(
                dayPlan: result!.plan.week[index],
                initiallyExpanded: index == expandedDayIndex,
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _DayPlanCard extends StatefulWidget {
  const _DayPlanCard({
    required this.dayPlan,
    required this.initiallyExpanded,
  });

  final DietDayPlan dayPlan;
  final bool initiallyExpanded;

  @override
  State<_DayPlanCard> createState() => _DayPlanCardState();
}

class _DayPlanCardState extends State<_DayPlanCard>
    with SingleTickerProviderStateMixin {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
  }

  @override
  void didUpdateWidget(_DayPlanCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dayPlan.day != widget.dayPlan.day ||
        oldWidget.initiallyExpanded != widget.initiallyExpanded) {
      _isExpanded = widget.initiallyExpanded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalCalories = widget.dayPlan.mealEntries.fold<int>(
      0,
      (sum, entry) => sum + entry.meal.calories,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeInOutCubic,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _isExpanded
              ? AppColors.primary.withValues(alpha: 0.45)
              : AppColors.divider,
        ),
        boxShadow: _isExpanded
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : [],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            InkWell(
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.dayPlan.day,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$totalCalories kcal planned',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeInOutCubic,
              alignment: Alignment.topCenter,
              child: _isExpanded
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        children: widget.dayPlan.mealEntries
                            .map(_MealTile.new)
                            .toList(),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

class _MealTile extends StatelessWidget {
  const _MealTile(this.entry);

  final DietMealEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: _mealColor(entry.label).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _mealIcon(entry.label),
              color: _mealColor(entry.label),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        entry.label,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${entry.meal.calories} kcal',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  entry.meal.name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  entry.meal.description,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanStatusBanner extends StatelessWidget {
  const _PlanStatusBanner({required this.result});

  final DietPlanResult result;

  @override
  Widget build(BuildContext context) {
    final isFallback = result.isFallback;
    final color = isFallback ? AppColors.accent : AppColors.primary;
    final message = isFallback
        ? result.message ?? 'Showing a safe starter plan.'
        : 'Loaded from this week\'s cache.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            isFallback
                ? Icons.info_outline_rounded
                : Icons.check_circle_outline_rounded,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanLoadingCard extends StatelessWidget {
  const _PlanLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: const Row(
        children: [
          RotatingLoadingIcon(size: 24, strokeWidth: 2.6),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'Preparing your weekly plan...',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardLoader extends StatelessWidget {
  const _DashboardLoader();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RotatingLoadingIcon(size: 28),
          SizedBox(height: 18),
          Text(
            'Loading your dashboard...',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({
    required this.message,
    required this.onRetry,
    required this.onSignOut,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                color: AppColors.error,
                size: 38,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Dashboard unavailable',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: onRetry,
                child: const Text('Retry'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                onPressed: onSignOut,
                child: const Text('Sign Out'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _mealIcon(String label) {
  switch (label) {
    case 'Breakfast':
      return Icons.wb_sunny_rounded;
    case 'Lunch':
      return Icons.lunch_dining_rounded;
    case 'Dinner':
      return Icons.dinner_dining_rounded;
    default:
      return Icons.local_cafe_rounded;
  }
}

Color _mealColor(String label) {
  switch (label) {
    case 'Breakfast':
      return const Color(0xFFFFA726);
    case 'Lunch':
      return AppColors.primary;
    case 'Dinner':
      return const Color(0xFF5C6BC0);
    default:
      return AppColors.accent;
  }
}
