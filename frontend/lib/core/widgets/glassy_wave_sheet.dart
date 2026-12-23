import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Visual tone for a floating glassy action sheet.
enum GlassySheetTone {
  mint,
  coral,
}

/// Opens a floating rounded glassy bottom sheet matching the FlatLedger
/// Dark / Light action sheet design language (`34px` radius, `11px` outer
/// horizontal margin, `600px` web width cap, keyboard-safe insets).
Future<T?> showGlassyWaveSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    isDismissible: isDismissible,
    enableDrag: isDismissible,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: isDark ? 0.68 : 0.46),
    builder: builder,
  );
}

/// Color palette resolved from [GlassySheetTone] and [Brightness].
class GlassySheetPalette {
  final Color surface;
  final Color rimBorder;
  final Color headerGlow;
  final Color silkTint;
  final Color accent;
  final Color accentForeground;
  final Color badgeBg;
  final Color badgeForeground;
  final Color cardSurface;
  final Color cardBorder;
  final Color selectedCardTint;
  final Color closeBg;
  final Color closeIcon;
  final Color title;
  final Color subtitle;

  const GlassySheetPalette({
    required this.surface,
    required this.rimBorder,
    required this.headerGlow,
    required this.silkTint,
    required this.accent,
    required this.accentForeground,
    required this.badgeBg,
    required this.badgeForeground,
    required this.cardSurface,
    required this.cardBorder,
    required this.selectedCardTint,
    required this.closeBg,
    required this.closeIcon,
    required this.title,
    required this.subtitle,
  });

  factory GlassySheetPalette.of(BuildContext context, GlassySheetTone tone) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCoral = tone == GlassySheetTone.coral;

    if (isDark) {
      return GlassySheetPalette(
        surface: const Color(0xFF141E26),
        rimBorder: Colors.white.withValues(alpha: 0.12),
        headerGlow: isCoral
            ? const Color(0xFFD65A5A).withValues(alpha: 0.24)
            : const Color(0xFF3CC4B8).withValues(alpha: 0.22),
        silkTint: isCoral
            ? const Color(0xFFF69A9A)
            : const Color(0xFF7BE8DC),
        accent: isCoral ? const Color(0xFFF28B8B) : const Color(0xFF4FD1C5),
        accentForeground: isCoral
            ? const Color(0xFF260D0D)
            : const Color(0xFF0A1F20),
        badgeBg: isCoral ? const Color(0xFFDF6F6F) : const Color(0xFF4FD1C5),
        badgeForeground: const Color(0xFF0E181B),
        cardSurface: const Color(0xFF1B2732),
        cardBorder: Colors.white.withValues(alpha: 0.08),
        selectedCardTint: isCoral
            ? const Color(0xFFD65A5A).withValues(alpha: 0.12)
            : const Color(0xFF4FD1C5).withValues(alpha: 0.11),
        closeBg: Colors.white.withValues(alpha: 0.11),
        closeIcon: Colors.white.withValues(alpha: 0.88),
        title: Colors.white,
        subtitle: const Color(0xFF9EB0BD),
      );
    }

    return GlassySheetPalette(
      surface: Colors.white,
      rimBorder: const Color(0xFFD6E3E8),
      headerGlow: isCoral
          ? const Color(0xFFE06D6D).withValues(alpha: 0.15)
          : const Color(0xFF2AA79B).withValues(alpha: 0.15),
      silkTint: isCoral
          ? const Color(0xFFE47B7B)
          : const Color(0xFF42C5B8),
      accent: isCoral ? const Color(0xFFC93D3D) : const Color(0xFF2AA79B),
      accentForeground: Colors.white,
      badgeBg: isCoral ? const Color(0xFFC93D3D) : const Color(0xFF2AA79B),
      badgeForeground: Colors.white,
      cardSurface: const Color(0xFFFFFFFF),
      cardBorder: const Color(0xFFE2ECF0),
      selectedCardTint: isCoral
          ? const Color(0xFFC93D3D).withValues(alpha: 0.07)
          : const Color(0xFF2AA79B).withValues(alpha: 0.08),
      closeBg: const Color(0xFFEBF1F4),
      closeIcon: const Color(0xFF43535D),
      title: const Color(0xFF111A21),
      subtitle: const Color(0xFF5D707D),
    );
  }
}

/// Reusable floating rounded sheet shell with tinted silk wave header,
/// centered hero artwork + floating badge, title, subtitle, content body,
/// primary pill CTA, and separate cancellation button.
class GlassyWaveSheet extends StatelessWidget {
  final GlassySheetTone tone;
  final Widget hero;
  final IconData badgeIcon;
  final String title;
  final String? subtitle;
  final InlineSpan? subtitleSpan;
  final Widget? body;
  final String? primaryLabel;
  final VoidCallback? onPrimaryPressed;
  final bool isBusy;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryPressed;
  final bool secondaryDestructive;
  final bool secondaryOutlined;
  final VoidCallback? onClosePressed;

  const GlassyWaveSheet({
    super.key,
    required this.tone,
    required this.hero,
    required this.badgeIcon,
    required this.title,
    this.subtitle,
    this.subtitleSpan,
    this.body,
    this.primaryLabel,
    this.onPrimaryPressed,
    this.isBusy = false,
    this.secondaryLabel,
    this.onSecondaryPressed,
    this.secondaryDestructive = false,
    this.secondaryOutlined = false,
    this.onClosePressed,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = GlassySheetPalette.of(context, tone);
    final media = MediaQuery.of(context);
    final bottomPad =
        media.viewInsets.bottom + math.max(12.0, media.padding.bottom);
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return AnimatedPadding(
      duration: disableAnim ? Duration.zero : const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.fromLTRB(11, 12, 11, bottomPad),
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 600,
            maxHeight: math.max(320.0, media.size.height * 0.88 - media.viewInsets.bottom),
          ),
          child: Material(
            color: Colors.transparent,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(34),
                border: Border.all(
                  color: palette.rimBorder,
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.56 : 0.18),
                    blurRadius: 32,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(34),
                child: Stack(
                  children: [
                    // Subtle radial ambient glow under header silk
                    Positioned(
                      top: -54,
                      left: 0,
                      right: 0,
                      height: 180,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: Alignment.topCenter,
                              radius: 1.05,
                              colors: [
                                palette.headerGlow,
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Tinted silk ribbon wave texture
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 124,
                      child: IgnorePointer(
                        child: ExcludeSemantics(
                          child: Opacity(
                            opacity: isDark ? 0.48 : 0.68,
                            child: ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black,
                                  Colors.black,
                                  Colors.transparent,
                                ],
                                stops: [0.0, 0.12, 0.55, 1.0],
                              ).createShader(bounds),
                              blendMode: BlendMode.dstIn,
                              child: ColorFiltered(
                                colorFilter: ColorFilter.mode(
                                  palette.silkTint,
                                  BlendMode.modulate,
                                ),
                                child: Image.asset(
                                  'assets/sheets/silk.webp',
                                  fit: BoxFit.cover,
                                  alignment: Alignment.center,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Narrow specular rim highlight along the top edge
                    Positioned(
                      top: 0,
                      left: 28,
                      right: 28,
                      height: 1.2,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                Colors.white.withValues(
                                  alpha: isDark ? 0.34 : 0.90,
                                ),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Scrollable main column
                    SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(19, 10, 19, 14),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Grabber pill
                          Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.24)
                                  : const Color(0xFFBAC8D0),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Hero artwork + floating action badge
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              hero,
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: Container(
                                  width: 31,
                                  height: 31,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: palette.badgeBg,
                                    border: Border.all(
                                      color: palette.surface,
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.22),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    badgeIcon,
                                    size: 16,
                                    color: palette.badgeForeground,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              height: 1.15,
                              color: palette.title,
                            ),
                          ),

                          if (subtitleSpan != null ||
                              (subtitle != null && subtitle!.isNotEmpty)) ...[
                            const SizedBox(height: 7),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Text.rich(
                                subtitleSpan ?? TextSpan(text: subtitle!),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  height: 1.35,
                                  color: palette.subtitle,
                                ),
                              ),
                            ),
                          ],

                          if (body != null) ...[
                            const SizedBox(height: 18),
                            body!,
                          ],

                          if (primaryLabel != null) ...[
                            const SizedBox(height: 18),
                            SizedBox(
                              width: double.infinity,
                              height: 51,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: palette.accent,
                                  foregroundColor: palette.accentForeground,
                                  disabledBackgroundColor: palette.accent
                                      .withValues(alpha: isDark ? 0.36 : 0.45),
                                  disabledForegroundColor: palette
                                      .accentForeground
                                      .withValues(alpha: 0.72),
                                  elevation: 0,
                                  shadowColor: Colors.transparent,
                                  shape: const StadiumBorder(),
                                  textStyle: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                onPressed:
                                    isBusy ? null : onPrimaryPressed,
                                child: isBusy
                                    ? SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: palette.accentForeground,
                                        ),
                                      )
                                    : Text(primaryLabel!),
                              ),
                            ),
                          ],

                          if (secondaryLabel != null) ...[
                            SizedBox(height: secondaryOutlined ? 10 : 4),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: secondaryOutlined
                                  ? OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: palette.cardSurface,
                                        foregroundColor: secondaryDestructive
                                            ? (isDark
                                                ? const Color(0xFFF28B8B)
                                                : const Color(0xFFC93D3D))
                                            : palette.title,
                                        side: BorderSide(
                                          color: palette.cardBorder,
                                        ),
                                        elevation: isDark ? 0 : 1,
                                        shadowColor: Colors.black
                                            .withValues(alpha: 0.08),
                                        shape: const StadiumBorder(),
                                        textStyle: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      onPressed: isBusy
                                          ? null
                                          : (onSecondaryPressed ??
                                              () =>
                                                  Navigator.of(context).pop()),
                                      child: Text(secondaryLabel!),
                                    )
                                  : TextButton(
                                      style: TextButton.styleFrom(
                                        foregroundColor: secondaryDestructive
                                            ? (isDark
                                                ? const Color(0xFFF28B8B)
                                                : const Color(0xFFC93D3D))
                                            : palette.title,
                                        shape: const StadiumBorder(),
                                        textStyle: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      onPressed: isBusy
                                          ? null
                                          : (onSecondaryPressed ??
                                              () =>
                                                  Navigator.of(context).pop()),
                                      child: Text(secondaryLabel!),
                                    ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Top-right Close (X) button with >= 48x48 hit target
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Semantics(
                        button: true,
                        label: 'Close',
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: isBusy
                                ? null
                                : (onClosePressed ??
                                    () => Navigator.of(context).pop()),
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: Center(
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: palette.closeBg,
                                  ),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: palette.closeIcon,
                                  ),
                                ),
                              ),
                            ),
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

/// Inner rounded card surface for grouped status rows, retention notices,
/// or action rows inside [GlassyWaveSheet].
class GlassySheetCard extends StatelessWidget {
  final GlassySheetTone tone;
  final List<Widget> children;

  const GlassySheetCard({
    super.key,
    this.tone = GlassySheetTone.mint,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final palette = GlassySheetPalette.of(context, tone);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.cardBorder, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.07)
                      : const Color(0xFFE7EFF2),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Standardized status / info row used in Deletion Review and Remove Member sheets.
class GlassyStatusRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String detail;

  const GlassyStatusRow({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : const Color(0xFF111A21),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.32,
                    color: isDark
                        ? const Color(0xFF9EB0BD)
                        : const Color(0xFF5D707D),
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
