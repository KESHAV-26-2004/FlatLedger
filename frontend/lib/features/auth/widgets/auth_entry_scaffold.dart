import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/theme_reveal_host.dart';

/// Shared responsive layout for Login and Create Account screens:
/// - Top stage with soft mint wash, 28-curve ribbon waves, glints, brand bar,
///   and circular Telegram-reveal theme switcher (`40px` circle, `48px` hit).
/// - Hero illustration (`home.webp` / `move.webp`) that collapses smoothly
///   when a software keyboard opens or vertical space is tight.
/// - Continuous elevated bottom surface (`32px` top corners, subtle rim border)
///   extending to the bottom safe area inside a single scrollable container.
class AuthEntryScaffold extends StatelessWidget {
  final String heroAssetPath;
  final double heroMaxWidth;
  final String title;
  final String? subtitle;
  final Widget? headerExtra;
  final bool centerHeader;
  final Widget formContent;

  const AuthEntryScaffold({
    super.key,
    required this.heroAssetPath,
    required this.heroMaxWidth,
    required this.title,
    this.subtitle,
    this.headerExtra,
    this.centerHeader = false,
    required this.formContent,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final animDuration =
        disableAnim ? Duration.zero : const Duration(milliseconds: 180);

    final stageBg =
        isDark ? const Color(0xFF0E161B) : const Color(0xFFEEF7F6);
    final cardSurface =
        isDark ? const Color(0xFF171F28) : const Color(0xFFFFFFFF);
    final cardRim = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFD6E2E7);
    final subtitleColor =
        isDark ? const Color(0xFF9BAAB7) : const Color(0xFF556573);

    return Scaffold(
      backgroundColor: stageBg,
      resizeToAvoidBottomInset: true,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final media = MediaQuery.of(context);
          final keyboardVisible = media.viewInsets.bottom > 0;
          final compactHero =
              keyboardVisible || constraints.maxHeight < 620;

          final stageHeight = compactHero
              ? 0.0
              : (constraints.maxHeight * 0.275).clamp(164.0, 244.0);
          final artWidth = math.min(
            heroMaxWidth,
            constraints.maxWidth - 48,
          );

          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Stack(
                  children: [
                    // Stage ambient glow, waves, and glints behind top area
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: math.max(220.0, stageHeight + 130),
                      child: IgnorePointer(
                        child: ExcludeSemantics(
                          child: CustomPaint(
                            painter: AuthStageBackdropPainter(
                              isDark: isDark,
                              showWaveAndGlints: !compactHero,
                            ),
                          ),
                        ),
                      ),
                    ),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top Safe Area + 54px Brand Row
                        SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 6, 16, 4),
                            child: SizedBox(
                              height: 54,
                              child: Row(
                                children: [
                                  ExcludeSemantics(
                                    child: Image.asset(
                                      'assets/branding/mark/flatledger_mark.png',
                                      width: 30,
                                      height: 30,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'FlatLedger',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.3,
                                        color: isDark
                                            ? Colors.white
                                            : const Color(0xFF111A21),
                                      ),
                                    ),
                                  ),
                                  const _AuthThemeCircleButton(),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // Collapsible Hero Illustration Stage
                        AnimatedContainer(
                          duration: animDuration,
                          curve: Curves.easeOutCubic,
                          height: stageHeight,
                          clipBehavior: Clip.hardEdge,
                          decoration: const BoxDecoration(),
                          child: AnimatedOpacity(
                            duration: animDuration,
                            opacity: compactHero ? 0.0 : 1.0,
                            child: compactHero
                                ? const SizedBox.shrink()
                                : Center(
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        20,
                                        2,
                                        20,
                                        10,
                                      ),
                                      child: ExcludeSemantics(
                                        child: Image.asset(
                                          heroAssetPath,
                                          width: artWidth,
                                          height: math.max(
                                            110.0,
                                            stageHeight - 12,
                                          ),
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                        ),

                        if (compactHero) const SizedBox(height: 6),

                        // Continuous Elevated Sheet Card extending to bottom
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: cardSurface,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(32),
                              ),
                              border: Border.all(color: cardRim, width: 1),
                            ),
                            child: SafeArea(
                              top: false,
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  24,
                                  compactHero ? 22 : 28,
                                  24,
                                  18,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      title,
                                      textAlign: centerHeader
                                          ? TextAlign.center
                                          : TextAlign.start,
                                      style: TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.5,
                                        height: 1.15,
                                        color: isDark
                                            ? Colors.white
                                            : const Color(0xFF111A21),
                                      ),
                                    ),
                                    if (!compactHero &&
                                        subtitle != null &&
                                        subtitle!.isNotEmpty) ...[
                                      const SizedBox(height: 7),
                                      Text(
                                        subtitle!,
                                        textAlign: centerHeader
                                            ? TextAlign.center
                                            : TextAlign.start,
                                        style: TextStyle(
                                          fontSize: 15,
                                          height: 1.35,
                                          color: subtitleColor,
                                        ),
                                      ),
                                    ],
                                    if (headerExtra != null) headerExtra!,
                                    SizedBox(height: compactHero ? 18 : 22),
                                    formContent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 40px circular Sun/Moon toggle button with >= 48px tap target wired to
/// [ThemeRevealHost] so auth screens share the circular theme transition.
class _AuthThemeCircleButton extends StatefulWidget {
  const _AuthThemeCircleButton();

  @override
  State<_AuthThemeCircleButton> createState() => _AuthThemeCircleButtonState();
}

class _AuthThemeCircleButtonState extends State<_AuthThemeCircleButton> {
  final GlobalKey _iconKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nextMode = isDark ? ThemeMode.light : ThemeMode.dark;
    final circleBg = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.white.withValues(alpha: 0.86);
    final circleBorder = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : const Color(0xFFD0DDE3);
    final iconColor = isDark ? Colors.white : const Color(0xFF1F2D37);
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      label: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      child: Tooltip(
        message: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
        child: InkWell(
          key: _iconKey,
          customBorder: const CircleBorder(),
          onTap: () {
            final origin = globalCenterOfKey(_iconKey);
            final host = ThemeRevealHost.of(context);
            if (host != null) {
              host.switchTheme(newMode: nextMode, origin: origin);
            }
          },
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: circleBg,
                  border: Border.all(color: circleBorder, width: 1),
                ),
                child: AnimatedSwitcher(
                  duration: disableAnim
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  child: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    key: ValueKey(isDark),
                    size: 20,
                    color: iconColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Builds clean single-box InputDecoration with hintText (`Email` / `Password` /
/// `Name`), leading icon, 62px min height, 12px radius, and 2px focus ring.
InputDecoration buildAuthFieldDecoration(
  BuildContext context, {
  required IconData icon,
  required String hintText,
  Widget? suffixIcon,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final accent = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF38B2AC);
  final coral = isDark ? const Color(0xFFFC8181) : const Color(0xFFD9383A);
  final fill = isDark ? const Color(0xFF1F2833) : const Color(0xFFF3F6F8);
  final border = isDark ? const Color(0xFF34414F) : const Color(0xFFD4DEE4);
  final iconColor =
      isDark ? const Color(0xFF9FB0BD) : const Color(0xFF5D707D);
  final hintColor =
      isDark ? const Color(0xFF8C9CA8) : const Color(0xFF6B7C88);

  return InputDecoration(
    filled: true,
    fillColor: fill,
    hintText: hintText,
    hintStyle: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      color: hintColor,
    ),
    prefixIcon: Padding(
      padding: const EdgeInsets.only(left: 16, right: 12),
      child: Icon(icon, size: 21, color: iconColor),
    ),
    prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    suffixIcon: suffixIcon,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
    errorMaxLines: 3,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: border, width: 1),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: border, width: 1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: accent, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: coral, width: 1.5),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: coral, width: 2),
    ),
  );
}

/// 54px pill primary CTA with 0.97 press scale (90ms), forward arrow,
/// and compact in-place spinner during submission.
class AuthPrimaryCapsuleButton extends StatefulWidget {
  final String label;
  final IconData trailingIcon;
  final bool loading;
  final VoidCallback? onPressed;

  const AuthPrimaryCapsuleButton({
    super.key,
    required this.label,
    this.trailingIcon = Icons.arrow_forward_rounded,
    required this.loading,
    required this.onPressed,
  });

  @override
  State<AuthPrimaryCapsuleButton> createState() =>
      _AuthPrimaryCapsuleButtonState();
}

class _AuthPrimaryCapsuleButtonState extends State<AuthPrimaryCapsuleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final fillColor =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF38B2AC);
    const inkColor = Color(0xFF0B1E20);

    return AnimatedScale(
      scale: _pressed && !disableAnim ? 0.97 : 1.0,
      duration:
          disableAnim ? Duration.zero : const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      child: GestureDetector(
        onTapDown: widget.loading || widget.onPressed == null
            ? null
            : (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          if (_pressed) setState(() => _pressed = false);
        },
        onTapCancel: () {
          if (_pressed) setState(() => _pressed = false);
        },
        child: SizedBox(
          width: double.infinity,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: fillColor,
                foregroundColor: inkColor,
                disabledBackgroundColor: fillColor.withValues(alpha: 0.65),
                disabledForegroundColor: inkColor.withValues(alpha: 0.7),
                elevation: 0,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: widget.loading ? null : widget.onPressed,
              child: widget.loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.3,
                        color: inkColor,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(widget.label),
                        const SizedBox(width: 8),
                        Icon(widget.trailingIcon, size: 19),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// >= 48px centered bottom cross-link between Login and Create Account.
class AuthBottomCrossLink extends StatelessWidget {
  final String promptText;
  final String actionText;
  final VoidCallback? onTap;

  const AuthBottomCrossLink({
    super.key,
    required this.promptText,
    required this.actionText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? const Color(0xFF9FB0BD) : const Color(0xFF556573);
    final linkColor =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF0E7C73);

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
                    color: linkColor,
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

class AuthStageBackdropPainter extends CustomPainter {
  final bool isDark;
  final bool showWaveAndGlints;
  final bool showGlints;
  final double waveTopRatio;

  const AuthStageBackdropPainter({
    required this.isDark,
    required this.showWaveAndGlints,
    this.showGlints = true,
    this.waveTopRatio = 0.25,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.56);
    final glowRadius = math.max(size.width * 0.55, 190.0);
    final glowColor = isDark
        ? const Color(0xFF4FD1C5).withValues(alpha: 0.16)
        : const Color(0xFF38B2AC).withValues(alpha: 0.14);

    canvas.drawCircle(
      center,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [glowColor, glowColor.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: glowRadius)),
    );

    if (!showWaveAndGlints) return;

    final waveStroke =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF38B2AC);
    final edgeAlpha = isDark ? 0.83 : 0.71;
    final sx = size.width / 390.0;
    final sy = 180.0 / 180.0;
    final topOffset = math.max(24.0, size.height * waveTopRatio);
    final waveRect = Rect.fromLTWH(0, topOffset, size.width, 180);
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
          waveStroke.withValues(alpha: a),
          waveStroke.withValues(alpha: 0),
          waveStroke.withValues(alpha: 0),
          waveStroke.withValues(alpha: a),
        ],
        stops: const [0.0, 0.44, 0.56, 1.0],
      ).createShader(waveRect);

      final y0 = topOffset + (31.0 + i * 3.8) * sy;
      final c1y = topOffset + (36.0 + i * 2.7) * sy;
      final c2y = topOffset + (168.0 - i * 2.5) * sy;
      final midX = 168.0 * sx;
      final midY = topOffset + (130.0 - i * 0.07) * sy;
      final s1x = 284.0 * sx;
      final s1y = 2 * midY - c2y;
      final s2y = topOffset + (-6.0 + i * 5.1) * sy;
      final endY = topOffset + (62.0 + i * 3.1) * sy;

      final path = Path()
        ..moveTo(-10 * sx, y0)
        ..cubicTo(50 * sx, c1y, 52 * sx, c2y, midX, midY)
        ..cubicTo(s1x, s1y, 336 * sx, s2y, 410 * sx, endY);

      canvas.drawPath(path, wavePaint);
    }

    if (!showGlints) return;

    // 3 small four-point glints matching Auth-1..4
    final glintColor =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF2AA79B);
    _drawGlint(
      canvas,
      Offset(size.width * 0.125, topOffset + 46),
      8.0,
      glintColor.withValues(alpha: isDark ? 0.80 : 0.82),
    );
    _drawGlint(
      canvas,
      Offset(size.width * 0.07, topOffset + 64),
      4.5,
      glintColor.withValues(alpha: isDark ? 0.58 : 0.62),
    );
    _drawGlint(
      canvas,
      Offset(size.width * 0.885, topOffset + 68),
      5.5,
      glintColor.withValues(alpha: isDark ? 0.78 : 0.82),
    );
  }

  void _drawGlint(Canvas canvas, Offset center, double radius, Color color) {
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
  bool shouldRepaint(covariant AuthStageBackdropPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.showWaveAndGlints != showWaveAndGlints ||
        oldDelegate.showGlints != showGlints ||
        oldDelegate.waveTopRatio != waveTopRatio;
  }
}
