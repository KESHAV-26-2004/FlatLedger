import 'package:flutter/material.dart';

/// A lightweight, dependency-free shimmer skeleton box for loading states.
///
/// Works identically on Flutter Web and Mobile without external packages and
/// respects [MediaQuery.disableAnimationsOf] by rendering a static surface.
class ShimmerSkeleton extends StatefulWidget {
  final double? width;
  final double height;
  final BorderRadiusGeometry borderRadius;
  final bool isCircle;

  const ShimmerSkeleton({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.isCircle = false,
  });

  const ShimmerSkeleton.circle({
    super.key,
    required double size,
  })  : width = size,
        height = size,
        borderRadius = const BorderRadius.all(Radius.circular(999)),
        isCircle = true;

  @override
  State<ShimmerSkeleton> createState() => _ShimmerSkeletonState();
}

class _ShimmerSkeletonState extends State<ShimmerSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.black.withValues(alpha: 0.06);
    final highlightColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.12);

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final shape = widget.isCircle ? BoxShape.circle : BoxShape.rectangle;

    if (reduceMotion) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: baseColor,
          shape: shape,
          borderRadius: widget.isCircle ? null : widget.borderRadius,
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final slide = (_controller.value * 2) - 1;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            shape: shape,
            borderRadius: widget.isCircle ? null : widget.borderRadius,
            gradient: LinearGradient(
              begin: Alignment(slide - 1, -0.2),
              end: Alignment(slide + 1, 0.2),
              colors: [baseColor, highlightColor, baseColor],
              stops: const [0.1, 0.5, 0.9],
            ),
          ),
        );
      },
    );
  }
}

/// A rounded One UI style skeleton card used for loading lists (villas,
/// expenses, members, activities).
class ShimmerListCard extends StatelessWidget {
  final double height;
  final bool showLeadingCircle;
  final bool showTrailing;

  const ShimmerListCard({
    super.key,
    this.height = 72,
    this.showLeadingCircle = true,
    this.showTrailing = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Theme.of(context).colorScheme.outline.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        children: [
          if (showLeadingCircle) ...[
            const ShimmerSkeleton.circle(size: 42),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                ShimmerSkeleton(width: 140, height: 14),
                SizedBox(height: 8),
                ShimmerSkeleton(width: 90, height: 10),
              ],
            ),
          ),
          if (showTrailing) ...[
            const SizedBox(width: 12),
            const ShimmerSkeleton(width: 56, height: 16),
          ],
        ],
      ),
    );
  }
}

/// Smoothly cross-fades between loading skeletons and loaded content.
class SmoothLoadSwitcher extends StatelessWidget {
  final bool isLoading;
  final Widget skeleton;
  final Widget child;

  const SmoothLoadSwitcher({
    super.key,
    required this.isLoading,
    required this.skeleton,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: isLoading
          ? KeyedSubtree(key: const ValueKey('skeleton'), child: skeleton)
          : KeyedSubtree(key: const ValueKey('content'), child: child),
    );
  }
}
