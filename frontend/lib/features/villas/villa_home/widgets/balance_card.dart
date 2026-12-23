import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../../../models/balance_model.dart';

class BalanceCard extends StatelessWidget {
  final VillaBalanceSummary summary;

  const BalanceCard({
    super.key,
    required this.summary,
  });

  double _measureLineWidth(
    BuildContext context,
    String text,
    TextStyle style,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    return painter.width;
  }

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final secondaryTextColor = isLight
        ? const Color(0xFF475569)
        : Colors.white.withValues(alpha: 0.72);
    final positiveColor =
        isLight ? Colors.green.shade700 : Colors.greenAccent;
    final negativeColor =
        isLight ? Colors.red.shade700 : Colors.redAccent;
    final isZero = summary.netBalance.abs() < 0.5;
    final statusColor = isZero
        ? Theme.of(context).colorScheme.primary
        : (summary.netBalance > 0 ? positiveColor : negativeColor);
    final amountTextColor = isLight ? const Color(0xFF0F172A) : Colors.white;

    final labelText = "YOUR BALANCE";
    final amountText = "₹${summary.netBalance.abs().toStringAsFixed(0)}";
    final statusText = isZero
        ? "All settled"
        : (summary.netBalance > 0
            ? "You will receive"
            : "You have to pay");

    final labelStyle = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.8,
      color: secondaryTextColor,
    );
    final amountStyle = TextStyle(
      fontSize: 40,
      fontWeight: FontWeight.w800,
      height: 1.05,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: amountTextColor,
    );
    final statusStyle = TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      color: statusColor,
    );

    final labelWidth = _measureLineWidth(context, labelText, labelStyle);
    final amountWidth = _measureLineWidth(context, amountText, amountStyle);
    final statusTextWidth = _measureLineWidth(context, statusText, statusStyle);
    final statusRowWidth =
        16.0 + 6.0 + statusTextWidth; // icon + gap + status label
    final neededTextWidth = math.max(
      labelWidth,
      math.max(amountWidth, statusRowWidth),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final bannerWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width - 40;
        final rightOffset = bannerWidth * 0.03;
        final idealArtWidth = bannerWidth * 0.49;
        final remainingForArt =
            bannerWidth - 22.0 - neededTextWidth - 12.0 - rightOffset;
        final rawArtWidth =
            math.min(idealArtWidth, math.max(0.0, remainingForArt));
        // Hide the decorative wallet before it gets too cramped or crowds text.
        final artWidth = rawArtWidth >= 72.0 ? rawArtWidth : 0.0;
        final textRightPadding =
            artWidth > 0 ? artWidth + rightOffset + 12.0 : 22.0;

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: isLight
                ? [
                    BoxShadow(
                      color: const Color(0xFF4199A4).withValues(alpha: 0.27),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                    BoxShadow(
                      color: const Color(0xFF528AA3).withValues(alpha: 0.08),
                      blurRadius: 7,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.32),
                      blurRadius: 22,
                      offset: const Offset(0, 9),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.14),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: const Alignment(-0.85, -0.50),
                  end: const Alignment(0.85, 0.50),
                  colors: isLight
                      ? const [
                          Color(0xFFFFFFFF),
                          Color(0xFFEAFBFA),
                          Color(0xFFB6E5F3),
                        ]
                      : const [
                          Color(0xFF1C3540),
                          Color(0xFF0C1C27),
                          Color(0xFF123B40),
                        ],
                  stops: isLight
                      ? const [0.0, 0.46, 1.0]
                      : const [0.0, 0.50, 1.0],
                ),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: IgnorePointer(
                        child: ExcludeSemantics(
                          child: CustomPaint(
                            painter: _BalanceBannerBackdropPainter(
                              isLight: isLight,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  if (artWidth > 0)
                    Positioned(
                      right: rightOffset,
                      top: 0,
                      bottom: 0,
                      width: artWidth,
                      child: IgnorePointer(
                        child: ExcludeSemantics(
                          child: Center(
                            child: FractionallySizedBox(
                              heightFactor: 0.82,
                              widthFactor: 1.0,
                              child: Image.asset(
                                'assets/balance/villa-wallet.webp',
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.medium,
                                errorBuilder: (_, __, ___) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      22,
                      24,
                      textRightPadding,
                      24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(labelText, style: labelStyle),
                        const SizedBox(height: 10),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(amountText, style: amountStyle),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isZero
                                  ? Icons.check_circle_outline_rounded
                                  : (summary.netBalance > 0
                                      ? Icons.south_west_rounded
                                      : Icons.north_east_rounded),
                              size: 16,
                              color: statusColor,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                statusText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: statusStyle,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Crisp glass rim border + top specular highlight matching the banner spec
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: isLight
                                ? const Color(0xFF69BAC9)
                                    .withValues(alpha: 0.38)
                                : Colors.white.withValues(alpha: 0.24),
                            width: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 24,
                    right: 24,
                    height: 1.2,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              Colors.white.withValues(
                                alpha: isLight ? 0.95 : 0.45,
                              ),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Static background painter for the Villa Home balance banner:
/// paints the soft elliptical teal/cyan glow behind the wallet, top-left glass
/// sheen, subtle sweeping vector ribbon curves, and small sparkle accents.
class _BalanceBannerBackdropPainter extends CustomPainter {
  final bool isLight;

  const _BalanceBannerBackdropPainter({required this.isLight});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Elliptical radial glow behind the right-side wallet artwork
    final glowCenter = isLight
        ? Offset(w * 0.83, h * 0.54)
        : Offset(w * 0.83, h * 0.65);
    final rx = isLight ? w * 0.56 : w * 0.65;
    final ry = isLight ? h * 1.20 : h * 1.32;

    canvas.save();
    canvas.translate(glowCenter.dx, glowCenter.dy);
    canvas.scale(1.0, ry / rx);
    final glowRect = Rect.fromCircle(center: Offset.zero, radius: rx);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: isLight
            ? [
                const Color(0xFF8CE5D6).withValues(alpha: 0.66),
                const Color(0xFF8CE5D6).withValues(alpha: 0.0),
              ]
            : [
                const Color(0xFF287B78),
                const Color(0xFF287B78).withValues(alpha: 0.0),
              ],
        stops: isLight ? const [0.0, 1.0] : const [0.0, 0.81],
      ).createShader(glowRect);
    canvas.drawCircle(Offset.zero, rx, glowPaint);
    canvas.restore();

    // 2. Soft diagonal top-left sheen in dark mode
    if (!isLight) {
      final sheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: const Alignment(-0.1, 0.2),
          colors: [
            Colors.white.withValues(alpha: 0.05),
            Colors.transparent,
          ],
        ).createShader(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, sheenPaint);
    }

    // 3. Fine sweeping vector curves & 4-point sparkles (viewBox 354 x 161)
    final sx = w / 354.0;
    final sy = h / 161.0;
    final trailColor =
        isLight ? const Color(0xFF268B88) : const Color(0xFF89F8E8);

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.65 * sx
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 13; i++) {
      final opacity = 0.14 + i * 0.009;
      strokePaint.color = trailColor.withValues(alpha: opacity);

      final y0 = (135.0 + i * 3.0) * sy;
      final cp1x = 110.0 * sx;
      final cp1y = (195.0 - i * 3.0) * sy;
      final cp2x = 175.0 * sx;
      final cp2y = (113.0 + i * 6.0) * sy;
      final x1 = 228.0 * sx;
      final y1 = (74.0 + i * 5.0) * sy;

      // Mirror cp2 across (x1, y1) matching SVG `S` cubic command
      final cp3x = 2.0 * x1 - cp2x;
      final cp3y = 2.0 * y1 - cp2y;
      final cp4x = 330.0 * sx;
      final cp4y = (10.0 + i * 3.0) * sy;
      final x2 = 366.0 * sx;
      final y2 = (18.0 + i * 4.0) * sy;

      final path = Path()
        ..moveTo(-5.0 * sx, y0)
        ..cubicTo(cp1x, cp1y, cp2x, cp2y, x1, y1)
        ..cubicTo(cp3x, cp3y, cp4x, cp4y, x2, y2);
      canvas.drawPath(path, strokePaint);
    }

    // 4-point sparkles + dot matching the SVG vector layer
    final sparklePaint = Paint()
      ..style = PaintingStyle.fill
      ..color = trailColor.withValues(alpha: isLight ? 0.42 : 0.55);

    _drawFourPointStar(canvas, sparklePaint, 186.0 * sx, 40.0 * sy, 7.0 * sx, 8.0 * sy);
    _drawFourPointStar(canvas, sparklePaint, 325.0 * sx, 98.0 * sy, 6.0 * sx, 6.0 * sy);
    canvas.drawCircle(Offset(169.0 * sx, 51.0 * sy), 1.4 * sx, sparklePaint);
  }

  void _drawFourPointStar(
    Canvas canvas,
    Paint paint,
    double cx,
    double cy,
    double rx,
    double ry,
  ) {
    final path = Path()
      ..moveTo(cx, cy - ry)
      ..quadraticBezierTo(cx + rx * 0.14, cy - ry * 0.14, cx + rx, cy)
      ..quadraticBezierTo(cx + rx * 0.14, cy + ry * 0.14, cx, cy + ry)
      ..quadraticBezierTo(cx - rx * 0.14, cy + ry * 0.14, cx - rx, cy)
      ..quadraticBezierTo(cx - rx * 0.14, cy - ry * 0.14, cx, cy - ry)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BalanceBannerBackdropPainter oldDelegate) =>
      oldDelegate.isLight != isLight;
}