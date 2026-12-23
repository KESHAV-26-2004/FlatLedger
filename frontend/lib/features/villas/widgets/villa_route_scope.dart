import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/theme_reveal_host.dart';
import '../../../models/user_villa_model.dart';
import '../../../providers/active_villa_provider.dart';
import '../../../providers/user_villas_provider.dart';

/// Only the villa root exits to the dashboard. Popping a detail page keeps
/// the selected villa and tab.
class VillaExitScope extends ConsumerWidget {
  const VillaExitScope({super.key, required this.child});
  final Widget child;

  static void back(BuildContext context, WidgetRef ref) {
    final route = ModalRoute.of(context)!;
    if (!route.isCurrent) return;
    if (context.canPop()) {
      context.pop();
    } else {
      // A villa opened by URL may have no dashboard underneath it.
      unawaited(ref.read(activeVillaProvider.notifier).leaveAfter(route.completed));
      context.go('/dashboard');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final route = ModalRoute.of(context)!;
    return PopScope<Object?>(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          unawaited(ref.read(activeVillaProvider.notifier).leaveAfter(route.completed));
        }
      },
      child: child,
    );
  }
}

/// Ensures [activeVillaProvider] is hydrated for [villaId] when a user lands
/// directly on a villa URL (e.g. after a browser reload on Flutter Web).
class VillaRouteScope extends ConsumerWidget {
  final String villaId;
  final Widget child;

  const VillaRouteScope({
    super.key,
    required this.villaId,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeVilla = ref.watch(activeVillaProvider);
    if (activeVilla?.villa.id == villaId) {
      return child;
    }

    final villasAsync = ref.watch(userVillasProvider);
    return villasAsync.when(
      loading: () => const _VillaScopeLoadingView(),
      error: (e, _) => _VillaScopeFallbackView(
        icon: Icons.cloud_off_rounded,
        title: 'Unable to load villa',
        message: e.toString(),
        onBackToVillas: () => context.go('/dashboard'),
      ),
      data: (userVillas) {
        UserVillaModel? match;
        for (final uv in userVillas) {
          if (uv.villa.id == villaId) {
            match = uv;
            break;
          }
        }

        if (match == null) {
          return _VillaScopeFallbackView(
            icon: Icons.domain_disabled_rounded,
            title: 'Villa unavailable',
            message: 'Villa not found or access denied.',
            onBackToVillas: () => context.go('/dashboard'),
          );
        }

        Future.microtask(() {
          if (!context.mounted || ModalRoute.of(context)?.isActive == false) return;
          final current = ref.read(activeVillaProvider);
          if (current?.villa.id != match!.villa.id) {
            ref.read(activeVillaProvider.notifier).selectVilla(match);
          }
        });

        return const _VillaScopeLoadingView();
      },
    );
  }
}

class _VillaScopeLoadingView extends StatelessWidget {
  const _VillaScopeLoadingView();

  @override
  Widget build(BuildContext context) {
    final bottomPadding = 24 + MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      appBar: AppBar(
        actions: const [
          ThemeToggleButton(),
          SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: EdgeInsets.fromLTRB(20, 8, 20, bottomPadding),
              children: const [
                ShimmerSkeleton(width: 170, height: 30),
                SizedBox(height: 18),
                ShimmerListCard(height: 108, showLeadingCircle: false),
                SizedBox(height: 14),
                ShimmerListCard(height: 76),
                SizedBox(height: 10),
                ShimmerListCard(height: 76),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VillaScopeFallbackView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final VoidCallback onBackToVillas;

  const _VillaScopeFallbackView({
    required this.icon,
    required this.title,
    required this.message,
    required this.onBackToVillas,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final cardColor = isDark ? const Color(0xFF1C2531) : Colors.white;
    final borderColor =
        isDark ? Colors.white.withValues(alpha: 0.11) : const Color(0xFFCBD5E0);
    final mint = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF087871);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
          onPressed: onBackToVillas,
        ),
        actions: const [
          ThemeToggleButton(),
          SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: mint.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(icon, size: 28, color: mint),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.4,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        onPressed: onBackToVillas,
                        child: const Text(
                          'Back to Villas',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
