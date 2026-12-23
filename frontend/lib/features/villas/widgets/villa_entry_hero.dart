import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/glassy_wave_sheet.dart';
import '../../../core/widgets/theme_reveal_host.dart';

/// Shared page shell for Villa creation and invitation-join screens.
/// Applies a 600px web width cap, safe area, keyboard viewInsets awareness,
/// back arrow AppBar, ThemeToggleButton, and consistent 30px bold left-aligned header.
class VillaEntryScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final bool disableBack;

  const VillaEntryScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.disableBack = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final subtitleColor =
        isDark ? const Color(0xFF9FB0BD) : const Color(0xFF526071);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
          onPressed: disableBack
              ? null
              : () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/dashboard');
                  }
                },
        ),
        actions: const [
          ThemeToggleButton(),
          SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                math.max(24.0, viewInsets.bottom + 16),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 600,
                    minHeight: math.max(0, constraints.maxHeight - 28),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.9,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.35,
                          color: subtitleColor,
                        ),
                      ),
                      child,
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Centered hero container with soft mint radial glow, 28-curve side ribbon
/// wave, concentric pedestal rings, and subtle 4-point sparkles.
/// Collapses cleanly when the software keyboard is open.
class VillaEntryHero extends StatelessWidget {
  final Widget child;
  final double expandedHeight;
  final double compactHeight;
  final bool compact;
  final bool goldSparkles;

  const VillaEntryHero({
    super.key,
    required this.child,
    this.expandedHeight = 212,
    this.compactHeight = 112,
    required this.compact,
    this.goldSparkles = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final targetHeight = compact ? compactHeight : expandedHeight;
    final animDuration =
        disableAnim ? Duration.zero : const Duration(milliseconds: 180);

    return AnimatedContainer(
      duration: animDuration,
      curve: Curves.easeOutCubic,
      height: targetHeight,
      width: double.infinity,
      child: ExcludeSemantics(
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // Edge-to-edge soft glow + ribbon wave + pedestal ellipses + stars
            Positioned(
              left: -20,
              right: -20,
              top: 0,
              bottom: 0,
              child: CustomPaint(
                painter: _VillaEntryBackdropPainter(
                  isDark: isDark,
                  compact: compact,
                  goldSparkles: goldSparkles,
                ),
              ),
            ),
            // Hero artwork smoothly scaled when keyboard is visible
            AnimatedScale(
              scale: compact ? 0.54 : 1.0,
              duration: animDuration,
              curve: Curves.easeOutCubic,
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

class _VillaEntryBackdropPainter extends CustomPainter {
  final bool isDark;
  final bool compact;
  final bool goldSparkles;

  const _VillaEntryBackdropPainter({
    required this.isDark,
    required this.compact,
    required this.goldSparkles,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.50);

    // 1) Soft mint radial ambient glow behind hero artwork
    final glowRadius = math.max(size.width * 0.44, 150.0);
    final glowColor = isDark
        ? const Color(0xFF4FD1C5).withValues(alpha: 0.17)
        : const Color(0xFF38B2AC).withValues(alpha: 0.15);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [glowColor, glowColor.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
    canvas.drawCircle(center, glowRadius, glowPaint);

    // 2) 28-curve ribbon wave matching entry_wave_dark / entry_wave_light SVGs
    final waveStrokeColor =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF38B2AC);
    final edgeAlpha = isDark ? 0.83 : 0.71;
    final sx = size.width / 390.0;
    final sy = size.height / 180.0;

    final waveBounds = Rect.fromLTWH(0, 0, size.width, size.height);
    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.94;

    for (var i = 0; i < 28; i++) {
      final pathAlpha = 0.120 + i * 0.006;
      final a = edgeAlpha * pathAlpha;
      wavePaint.shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          waveStrokeColor.withValues(alpha: a),
          waveStrokeColor.withValues(alpha: 0),
          waveStrokeColor.withValues(alpha: 0),
          waveStrokeColor.withValues(alpha: a),
        ],
        stops: const [0.0, 0.44, 0.56, 1.0],
      ).createShader(waveBounds);

      final y0 = (31.0 + i * 3.8) * sy;
      final c1y = (36.0 + i * 2.7) * sy;
      final c2y = (168.0 - i * 2.5) * sy;
      final midX = 168.0 * sx;
      final midY = (130.0 - i * 0.07) * sy;
      final s1x = 284.0 * sx; // reflection of (52, c2y) around (168, midY)
      final s1y = 2 * midY - c2y;
      final s2y = (-6.0 + i * 5.1) * sy;
      final endY = (62.0 + i * 3.1) * sy;

      final path = Path()
        ..moveTo(-10 * sx, y0)
        ..cubicTo(50 * sx, c1y, 52 * sx, c2y, midX, midY)
        ..cubicTo(s1x, s1y, 336 * sx, s2y, 410 * sx, endY);

      canvas.drawPath(path, wavePaint);
    }

    if (compact) return;

    // 3) Concentric elliptical floor rings under artwork base
    final ringColor =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF2AA79B);
    final ringCenterY = size.height * 0.85;
    final outerRect = Rect.fromCenter(
      center: Offset(center.dx, ringCenterY),
      width: math.min(size.width * 0.66, 260),
      height: 44,
    );
    final innerRect = Rect.fromCenter(
      center: Offset(center.dx, ringCenterY),
      width: math.min(size.width * 0.46, 182),
      height: 28,
    );
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = ringColor.withValues(alpha: isDark ? 0.22 : 0.20);
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = ringColor.withValues(alpha: isDark ? 0.30 : 0.26);

    canvas.drawOval(outerRect, outerPaint);
    canvas.drawOval(innerRect, innerPaint);

    // 4) Subtle 4-point sparkle stars
    final sparkleColor = goldSparkles
        ? (isDark ? const Color(0xFFE5B84B) : const Color(0xFFDAA520))
        : (isDark ? const Color(0xFF4FD1C5) : const Color(0xFF2AA79B));

    _drawFourPointStar(
      canvas,
      Offset(center.dx - 88, size.height * 0.26),
      goldSparkles ? 5.5 : 8.0,
      sparkleColor.withValues(alpha: isDark ? 0.78 : 0.82),
    );
    if (!goldSparkles) {
      _drawFourPointStar(
        canvas,
        Offset(center.dx - 112, size.height * 0.31),
        4.2,
        sparkleColor.withValues(alpha: isDark ? 0.60 : 0.64),
      );
    }
    _drawFourPointStar(
      canvas,
      Offset(center.dx + 88, size.height * 0.24),
      goldSparkles ? 9.0 : 5.2,
      sparkleColor.withValues(alpha: isDark ? 0.82 : 0.86),
    );
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
  ) {
    final inner = radius * 0.28;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + inner * 0.4,
        center.dy - inner * 0.4,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + inner * 0.4,
        center.dy + inner * 0.4,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.4,
        center.dy + inner * 0.4,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.4,
        center.dy - inner * 0.4,
        center.dx,
        center.dy - radius,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _VillaEntryBackdropPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.compact != compact ||
        oldDelegate.goldSparkles != goldSparkles;
  }
}

/// 54px pill primary CTA button matching the Create/Join Villa mockups.
class VillaEntryPrimaryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool ready;
  final bool loading;
  final VoidCallback? onPressed;

  const VillaEntryPrimaryButton({
    super.key,
    required this.icon,
    required this.label,
    required this.ready,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = ready
        ? (isDark ? const Color(0xFF4FD1C5) : const Color(0xFF2AA79B))
        : (isDark ? const Color(0xFF1F3438) : const Color(0xFF8ECAC4));
    final fgColor = ready
        ? (isDark ? const Color(0xFF0B1C1E) : Colors.white)
        : (isDark ? const Color(0xFF8EB0AE) : Colors.white.withValues(alpha: 0.92));

    return SizedBox(
      width: double.infinity,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: bgColor,
            foregroundColor: fgColor,
            disabledBackgroundColor: bgColor,
            disabledForegroundColor: fgColor,
            elevation: 0,
            shadowColor: Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: loading ? null : onPressed,
          child: loading
              ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.3,
                    color: fgColor,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 20),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Cross-navigation prompt below the main action (`>= 48px` touch target).
class VillaEntryCrossLink extends StatelessWidget {
  final String promptText;
  final String actionText;
  final VoidCallback? onTap;

  const VillaEntryCrossLink({
    super.key,
    required this.promptText,
    required this.actionText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? const Color(0xFF9FB0BD) : const Color(0xFF526071);
    final accent = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF0E8E84);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 5,
              children: [
                Text(
                  promptText,
                  style: TextStyle(fontSize: 14.5, color: muted),
                ),
                Text(
                  actionText,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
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

/// Confirms leaving an entry form when the user has unsaved input using the
/// shared FlatLedger floating glassy confirmation sheet.
Future<bool> confirmDiscardVillaDraft(
  BuildContext context, {
  required Widget hero,
  required IconData badgeIcon,
  required String title,
  String? message,
  InlineSpan? messageSpan,
  required String discardLabel,
}) async {
  final confirmed = await showGlassyWaveSheet<bool>(
    context: context,
    builder: (sheetContext) => GlassyWaveSheet(
      tone: GlassySheetTone.mint,
      hero: hero,
      badgeIcon: badgeIcon,
      title: title,
      subtitle: message,
      subtitleSpan: messageSpan,
      primaryLabel: 'Keep editing',
      onPrimaryPressed: () => Navigator.pop(sheetContext, false),
      secondaryLabel: discardLabel,
      secondaryDestructive: true,
      onSecondaryPressed: () => Navigator.pop(sheetContext, true),
      onClosePressed: () => Navigator.pop(sheetContext, false),
    ),
  );
  return confirmed == true;
}
