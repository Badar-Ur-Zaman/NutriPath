import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class AnimatedInputShell extends StatelessWidget {
  const AnimatedInputShell({
    super.key,
    required this.isFocused,
    required this.child,
    this.enabled = true,
    this.borderRadius = 16,
  });

  final bool isFocused;
  final bool enabled;
  final double borderRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final active = enabled && isFocused;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.symmetric(vertical: active ? 1 : 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: active ? AppColors.primary : AppColors.divider,
          width: active ? 1.8 : 1,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : [],
      ),
      child: child,
    );
  }
}
