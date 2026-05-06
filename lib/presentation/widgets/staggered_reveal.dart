import 'package:flutter/material.dart';

class StaggeredReveal extends StatelessWidget {
  const StaggeredReveal({
    super.key,
    required this.animation,
    required this.index,
    required this.child,
    this.totalItems = 8,
  });

  final Animation<double> animation;
  final int index;
  final int totalItems;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final itemCount = totalItems <= 0 ? 1 : totalItems;
    final start = (index / itemCount * 0.45).clamp(0.0, 0.82);
    final end = (start + 0.42).clamp(start + 0.08, 1.0);
    final curved = CurvedAnimation(
      parent: animation,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    final scale = Tween<double>(begin: 0.96, end: 1).animate(curved);

    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(scale: scale, child: child),
    );
  }
}
