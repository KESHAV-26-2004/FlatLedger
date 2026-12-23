import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/widgets/user_avatar.dart';

/// Shared money formatter for PersonDetail and Payment screens (always 2 decimals
/// with Indian comma grouping, e.g. ₹667.00 or ₹15,000.00).
String formatPaymentRupees(double amount, {bool includePlusSign = false}) {
  final isNegative = amount < 0;
  final abs = amount.abs();
  final fixed = abs.toStringAsFixed(2);
  final dotIdx = fixed.indexOf('.');
  final intPart = fixed.substring(0, dotIdx);
  final decPart = fixed.substring(dotIdx);

  String grouped;
  if (intPart.length <= 3) {
    grouped = intPart;
  } else {
    final lastThree = intPart.substring(intPart.length - 3);
    var rest = intPart.substring(0, intPart.length - 3);
    final chunks = <String>[];
    while (rest.length > 2) {
      chunks.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) chunks.insert(0, rest);
    grouped = '${chunks.join(',')},$lastThree';
  }

  final sign = isNegative ? '−' : (includePlusSign ? '+' : '');
  return '$sign₹$grouped$decPart';
}

/// Payer -> Recipient route strip with dashed/solid mint track and animated
/// gold rupee coin along a shallow arc while [isSaving] is true.
class PaymentRouteHeader extends StatefulWidget {
  final String payerName;
  final String? payerPhotoUrl;
  final String recipientName;
  final String? recipientPhotoUrl;
  final bool isSaving;
  final bool isDone;

  const PaymentRouteHeader({
    super.key,
    required this.payerName,
    this.payerPhotoUrl,
    required this.recipientName,
    this.recipientPhotoUrl,
    required this.isSaving,
    required this.isDone,
  });

  @override
  State<PaymentRouteHeader> createState() => _PaymentRouteHeaderState();
}

class _PaymentRouteHeaderState extends State<PaymentRouteHeader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _coinController;

  @override
  void initState() {
    super.initState();
    _coinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1550),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant PaymentRouteHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isSaving != widget.isSaving ||
        oldWidget.isDone != widget.isDone) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (widget.isSaving && !reduceMotion) {
      if (!_coinController.isAnimating) {
        _coinController.repeat();
      }
    } else {
      _coinController.stop();
    }
  }

  @override
  void dispose() {
    _coinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final mint = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF087871);
    final ringBorder =
        isDark ? Colors.white.withValues(alpha: 0.14) : const Color(0xFFCBD5E0);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RoutePersonNode(
          name: 'You',
          avatarName: widget.payerName,
          photoUrl: widget.payerPhotoUrl,
          ringBorder: ringBorder,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: SizedBox(
              height: 44,
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _coinController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _RouteCoinPainter(
                        progress: reduceMotion ? 0.5 : _coinController.value,
                        mint: mint,
                        showCoin: widget.isSaving && !widget.isDone,
                        solidLine: widget.isDone,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        _RoutePersonNode(
          name: widget.recipientName,
          avatarName: widget.recipientName,
          photoUrl: widget.recipientPhotoUrl,
          ringBorder: ringBorder,
        ),
      ],
    );
  }
}

class _RoutePersonNode extends StatelessWidget {
  final String name;
  final String avatarName;
  final String? photoUrl;
  final Color ringBorder;

  const _RoutePersonNode({
    required this.name,
    required this.avatarName,
    this.photoUrl,
    required this.ringBorder,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 82,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ringBorder, width: 1.5),
            ),
            child: UserAvatar(
              name: avatarName,
              photoUrl: photoUrl,
              radius: 27,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteCoinPainter extends CustomPainter {
  final double progress;
  final Color mint;
  final bool showCoin;
  final bool solidLine;

  const _RouteCoinPainter({
    required this.progress,
    required this.mint,
    required this.showCoin,
    required this.solidLine,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final trackY = size.height * 0.45;
    final startX = 6.0;
    final endX = size.width - 6.0;
    if (endX <= startX) return;

    final trackPaint = Paint()
      ..color = mint
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    if (solidLine) {
      canvas.drawLine(Offset(startX, trackY), Offset(endX, trackY), trackPaint);
      return;
    }

    const dashWidth = 4.5;
    const dashSpace = 5.0;
    var x = startX;
    while (x < endX) {
      final segEnd = math.min(x + dashWidth, endX);
      canvas.drawLine(Offset(x, trackY), Offset(segEnd, trackY), trackPaint);
      x += dashWidth + dashSpace;
    }

    if (!showCoin) return;

    final t = Curves.easeInOutCubic.transform(progress.clamp(0.0, 1.0));
    final coinX = startX + (endX - startX) * t;
    final arcLift = math.sin(t * math.pi) * 16.0;
    final coinCenter = Offset(coinX, trackY - arcLift);

    final double coinOpacity;
    if (t < 0.16) {
      coinOpacity = (t / 0.16).clamp(0.0, 1.0);
    } else if (t > 0.82) {
      coinOpacity = ((1.0 - t) / 0.18).clamp(0.0, 1.0);
    } else {
      coinOpacity = 1.0;
    }
    if (coinOpacity <= 0.01) return;

    final shadowPaint = Paint()
      ..color = const Color(0xFFFAB433).withValues(alpha: 0.36 * coinOpacity)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(coinCenter + const Offset(0, 3), 18, shadowPaint);

    final rect = Rect.fromCircle(center: coinCenter, radius: 17.5);
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFFFFF7BC).withValues(alpha: coinOpacity),
          const Color(0xFFFFB535).withValues(alpha: coinOpacity),
        ],
      ).createShader(rect);
    canvas.drawCircle(coinCenter, 17.5, fillPaint);

    final borderPaint = Paint()
      ..color = const Color(0xFFFFF4B3).withValues(alpha: coinOpacity)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(coinCenter, 17.5, borderPaint);

    final tp = TextPainter(
      text: TextSpan(
        text: '₹',
        style: TextStyle(
          color: const Color(0xFF724207).withValues(alpha: coinOpacity),
          fontSize: 19,
          fontWeight: FontWeight.w800,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      coinCenter - Offset(tp.width / 2, tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _RouteCoinPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.mint != mint ||
        oldDelegate.showCoin != showCoin ||
        oldDelegate.solidLine != solidLine;
  }
}

/// 90px mint glowing orb showing either an indeterminate spinning ring while
/// saving, or a 420ms traced checkmark + gentle scale pulse on success.
class PaymentStatusOrb extends StatefulWidget {
  final bool isDone;

  const PaymentStatusOrb({
    super.key,
    required this.isDone,
  });

  @override
  State<PaymentStatusOrb> createState() => _PaymentStatusOrbState();
}

class _PaymentStatusOrbState extends State<PaymentStatusOrb>
    with TickerProviderStateMixin {
  late final AnimationController _spinController;
  late final AnimationController _doneController;

  bool _didInitSync = false;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _doneController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isFirst = !_didInitSync;
    _didInitSync = true;
    _syncAnimations(isInit: isFirst);
  }

  @override
  void didUpdateWidget(covariant PaymentStatusOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isDone != widget.isDone) {
      _syncAnimations();
    }
  }

  void _syncAnimations({bool isInit = false}) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (widget.isDone) {
      _spinController.stop();
      if (reduceMotion) {
        _doneController.value = 1.0;
      } else if (!_doneController.isAnimating && _doneController.value < 1.0) {
        _doneController.forward(from: isInit ? 1.0 : 0.0);
      }
    } else {
      _doneController.value = 0.0;
      if (reduceMotion) {
        _spinController.stop();
      } else if (!_spinController.isAnimating) {
        _spinController.repeat();
      }
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    _doneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_spinController, _doneController]),
        builder: (context, _) {
          final doneT = widget.isDone ? _doneController.value : 0.0;
          final double scale;
          if (!widget.isDone || reduceMotion) {
            scale = 1.0;
          } else if (doneT < 0.65) {
            final localT = (doneT / 0.65).clamp(0.0, 1.0);
            scale = 0.72 + (1.09 - 0.72) * Curves.easeOut.transform(localT);
          } else {
            final localT = ((doneT - 0.65) / 0.35).clamp(0.0, 1.0);
            scale = 1.09 - (1.09 - 1.0) * Curves.easeOut.transform(localT);
          }

          return Transform.scale(
            scale: scale,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  center: Alignment(-0.45, -0.75),
                  radius: 1.25,
                  colors: [
                    Color(0xFFAFFFF2),
                    Color(0xFF4FD1C5),
                    Color(0xFF35B5AC),
                  ],
                  stops: [0.0, 0.65, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4FD1C5).withValues(alpha: 0.14),
                    blurRadius: 0,
                    spreadRadius: 10,
                  ),
                  BoxShadow(
                    color: const Color(0xFF4FD1C5).withValues(alpha: 0.07),
                    blurRadius: 0,
                    spreadRadius: 21,
                  ),
                  BoxShadow(
                    color: const Color(0xFF4FD1C5).withValues(alpha: 0.24),
                    blurRadius: 42,
                  ),
                ],
              ),
              child: CustomPaint(
                painter: widget.isDone
                    ? _CheckPainter(progress: doneT)
                    : _IndeterminateRingPainter(
                        rotation: reduceMotion ? 0.2 : _spinController.value,
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _IndeterminateRingPainter extends CustomPainter {
  final double rotation;

  const _IndeterminateRingPainter({required this.rotation});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const radius = 21.0;

    final trackPaint = Paint()
      ..color = const Color(0xFF143938).withValues(alpha: 0.22)
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = const Color(0xFF092724)
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final startAngle = (rotation * 2 * math.pi) - (math.pi / 2);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      math.pi * 0.65,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _IndeterminateRingPainter oldDelegate) {
    return oldDelegate.rotation != rotation;
  }
}

class _CheckPainter extends CustomPainter {
  final double progress;

  const _CheckPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeOut.transform(progress.clamp(0.0, 1.0));
    if (t <= 0.01) return;

    final sx = size.width / 56.0;
    final sy = size.height / 56.0;
    final p1 = Offset(14 * sx, 29 * sy);
    final p2 = Offset(24 * sx, 39 * sy);
    final p3 = Offset(43 * sx, 18 * sy);

    final paint = Paint()
      ..color = const Color(0xFF06342D)
      ..strokeWidth = 4.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path()..moveTo(p1.dx, p1.dy);
    if (t <= 0.42) {
      final segT = t / 0.42;
      path.lineTo(
        p1.dx + (p2.dx - p1.dx) * segT,
        p1.dy + (p2.dy - p1.dy) * segT,
      );
    } else {
      final segT = (t - 0.42) / 0.58;
      path.lineTo(p2.dx, p2.dy);
      path.lineTo(
        p2.dx + (p3.dx - p2.dx) * segT,
        p2.dy + (p3.dy - p2.dy) * segT,
      );
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CheckPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
