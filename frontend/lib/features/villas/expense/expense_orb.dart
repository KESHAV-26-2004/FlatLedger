import 'dart:math' as math;
import 'package:flutter/material.dart';

/// The rotating trail is independent of network latency. Only the confirmed
/// state plays the single ripple and draws the check.
class ExpenseOrb extends StatefulWidget {
  const ExpenseOrb({
    super.key,
    required this.sheet,
    required this.busy,
    required this.done,
    required this.warning,
    required this.tone,
    required this.icon,
  });
  final bool sheet, busy, done, warning;
  final Color tone;
  final IconData icon;

  @override
  State<ExpenseOrb> createState() => _ExpenseOrbState();
}

class _ExpenseOrbState extends State<ExpenseOrb>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(vsync: this);
  bool? _reduced;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced != reduced) {
      _reduced = reduced;
      _play();
    }
  }

  @override
  void didUpdateWidget(ExpenseOrb old) {
    super.didUpdateWidget(old);
    if (old.busy != widget.busy ||
        old.done != widget.done ||
        old.warning != widget.warning) {
      _play();
    }
  }

  void _play() {
    _motion.stop();
    if (_reduced == true || !(widget.busy || widget.done || widget.warning)) {
      _motion.value = 1;
    } else if (widget.busy) {
      _motion.repeat(period: const Duration(milliseconds: 1700));
    } else {
      _motion.duration = Duration(milliseconds: widget.done ? 680 : 350);
      _motion.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final small = widget.sheet;
    final diameter = small ? 60.0 : 112.0;
    final red = small && !widget.done && !widget.warning;
    final ink =
        red
            ? const Color(0xff561d24)
            : widget.warning
            ? const Color(0xff56340e)
            : const Color(0xff073936);
    final gradient =
        red
            ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xffffdcdc), Color(0xffff8a91)],
            )
            : RadialGradient(
              center: const Alignment(-.44, -.7),
              radius: .93,
              stops: const [0, .32, .69, 1],
              colors:
                  widget.warning
                      ? const [
                        Color(0xfffffae0),
                        Color(0xffffdd94),
                        Color(0xffffba59),
                        Color(0xffed8c39),
                      ]
                      : const [
                        Color(0xffd6fff9),
                        Color(0xff7af2e2),
                        Color(0xff40cbbf),
                        Color(0xff189f9a),
                      ],
            );
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          width: 260,
          height: small ? 98 : 212,
          child: AnimatedBuilder(
            animation: _motion,
            builder: (context, child) {
              final t = _motion.value;
              final moving = widget.busy && _reduced != true;
              final pulse = moving ? (1 - math.cos(t * math.pi * 2)) / 2 : 0.0;
              final pop = (t * (widget.done ? 680 / 450 : 1)).clamp(0.0, 1.0);
              final scale =
                  widget.done || widget.warning
                      ? (pop < .7
                          ? 0.78 + .28 * Curves.easeOut.transform(pop / .7)
                          : 1.06 - .06 * ((pop - .7) / .3))
                      : 1.0;
              return CustomPaint(
                painter: _Halo(
                  widget.tone,
                  small,
                  moving,
                  widget.done,
                  t,
                  pulse,
                ),
                child: Center(
                  child: Transform.scale(
                    scale: scale,
                    child: Container(
                      width: diameter,
                      height: diameter,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: gradient,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .28),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: widget.tone.withValues(alpha: .16),
                            blurRadius: 19,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child:
                          widget.done
                              ? CustomPaint(
                                size: Size.square(small ? 35 : 63),
                                painter: _DrawCheck(
                                  ((680 * t - 90) / 380).clamp(0.0, 1.0),
                                  ink,
                                ),
                              )
                              : Transform.translate(
                                offset: Offset(0, small ? 0 : -5 * pulse),
                                child: Transform.rotate(
                                  angle:
                                      -(small ? 35 : 6) * math.pi / 180 * pulse,
                                  child: Icon(
                                    widget.icon,
                                    size: small ? 29 : 51,
                                    color: ink,
                                  ),
                                ),
                              ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Halo extends CustomPainter {
  _Halo(this.color, this.sheet, this.busy, this.done, this.t, this.pulse);
  final Color color;
  final bool sheet, busy, done;
  final double t, pulse;
  @override
  void paint(Canvas c, Size size) {
    c.translate(size.width / 2, size.height / 2);
    final radius = sheet ? 44.5 : 88.5;
    final aura = (sheet ? 37 : 72) * (1 + .08 * pulse);
    final paint = Paint();
    Color tint(double a) => color.withValues(alpha: a.clamp(0.0, 1.0));
    c.drawCircle(
      Offset.zero,
      aura,
      paint..color = tint(.12 * (1 - .44 * pulse)),
    );
    c.drawCircle(
      Offset.zero,
      aura,
      paint
        ..style = PaintingStyle.stroke
        ..color = tint(.21 * (1 - .44 * pulse)),
    );
    final ripple =
        !done
            ? 1.0
            : t < .65
            ? 0.65 + .45 * Curves.easeOut.transform(t / .65)
            : 1.1 - .1 * (t - .65) / .35;
    c.drawCircle(
      Offset.zero,
      radius * ripple,
      paint..color = tint(.21 * (done ? math.min(1, t * 2) : 1)),
    );
    if (busy) {
      c.save();
      if (sheet) c.scale(-1, 1);
      c.rotate(t * math.pi * 2 - math.pi / 2);
      final rect = Rect.fromCircle(center: Offset.zero, radius: radius);
      c.drawCircle(
        Offset.zero,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = sheet ? 2 : 3
          ..shader = SweepGradient(
            colors: [tint(0), tint(0), color],
            stops: const [0, .6, 1],
          ).createShader(rect),
      );
      final tip = Offset(radius, 0);
      c.drawCircle(
        tip,
        6,
        Paint()
          ..color = color
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      c.drawCircle(tip, 4, Paint()..color = color);
      c.restore();
    }
    if (sheet) return;
    const stars = [
      (-109, -32, 14),
      (91, -58, 7),
      (102, 39, 15),
      (-86, 61, 6),
      (-65, -79, 8),
      (111, -16, 5),
    ];
    final p = done ? (t * 680 / 640).clamp(0.0, 1.0) : 1.0;
    for (final (i, s) in stars.indexed) {
      final pos =
          Offset(s.$1.toDouble(), s.$2.toDouble()) *
          Curves.easeOut.transform(p);
      final r =
          s.$3 /
          2 *
          (p < .7 ? 0.2 + 1.15 * p / .7 : 1.35 - .35 * (p - .7) / .3) *
          (1 + .08 * pulse);
      final star =
          Paint()
            ..color = tint((i.isEven ? 0.86 : .59) * p * (1 - .44 * pulse));
      if (i.isOdd) {
        c.drawCircle(pos, r * .9, star);
        continue;
      }
      final path = Path();
      for (int j = 0; j < 8; j++) {
        final pt =
            pos + Offset.fromDirection(j * math.pi / 4, j.isEven ? r : r * .37);
        if (j == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      c.drawPath(path..close(), star);
    }
  }

  @override
  bool shouldRepaint(_Halo old) =>
      old.t != t || old.color != color || old.busy != busy || old.done != done;
}

class _DrawCheck extends CustomPainter {
  _DrawCheck(this.progress, this.color);
  final double progress;
  final Color color;
  @override
  void paint(Canvas c, Size size) {
    final d = size.width;
    final path =
        Path()
          ..moveTo(.19 * d, .5 * d)
          ..lineTo(.41 * d, .72 * d)
          ..lineTo(.82 * d, .29 * d);
    final metric = path.computeMetrics().first;
    c.drawPath(
      metric.extractPath(0, metric.length * Curves.easeOut.transform(progress)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = d * .096
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_DrawCheck old) => progress != old.progress;
}
