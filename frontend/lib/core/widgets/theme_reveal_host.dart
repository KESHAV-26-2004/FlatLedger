import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Hosts the Blended "Liquid Shift + Ink" circular reveal animation when
/// switching between Light and Dark themes (850 ms in each direction):
/// - Dark -> Light: liquid paint blob with elastic slime lobes, merging
///   droplets, subtle 50%-reduced ink edge diffusion, and glass highlights
///   expands outward from the tapped toggle [Offset].
/// - Light -> Dark: the Light snapshot pulls back inward into the toggle
///   [Offset] with matching organic liquid edges and droplets.
///
/// Built with lightweight vector geometry and precomputed trig/seed tables
/// (no per-pixel Dart loops, no heavy blurs, no repeated screenshot captures)
/// for smooth performance across Android, iOS, and Web.
class ThemeRevealHost extends StatefulWidget {
  final Widget child;
  final Future<void> Function(ThemeMode mode) onApplyTheme;

  const ThemeRevealHost({
    super.key,
    required this.child,
    required this.onApplyTheme,
  });

  static ThemeRevealHostState? of(BuildContext context) {
    return context.findAncestorStateOfType<ThemeRevealHostState>();
  }

  @override
  State<ThemeRevealHost> createState() => ThemeRevealHostState();
}

class ThemeRevealHostState extends State<ThemeRevealHost>
    with SingleTickerProviderStateMixin {
  static const Duration _revealDuration = Duration(milliseconds: 850);

  final GlobalKey _boundaryKey = GlobalKey();
  late final AnimationController _controller;

  ui.Image? _snapshot;
  Offset _origin = Offset.zero;
  bool _isAnimating = false;
  bool _expandOutward = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _revealDuration,
    );
  }

  @override
  void dispose() {
    _snapshot?.dispose();
    _snapshot = null;
    _isAnimating = false;
    _controller.dispose();
    super.dispose();
  }

  void _clearSnapshot() {
    final oldSnapshot = _snapshot;
    _snapshot = null;
    if (mounted && _isAnimating) {
      setState(() => _isAnimating = false);
    } else {
      _isAnimating = false;
    }
    if (oldSnapshot != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        oldSnapshot.dispose();
      });
    }
  }

  /// Switches to [newMode] using the Liquid Shift + Ink transition:
  /// - Dark -> Light expands outward from [origin].
  /// - Light -> Dark pulls back inward into [origin].
  Future<void> switchTheme({
    required ThemeMode newMode,
    Offset? origin,
  }) async {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion || _isAnimating) {
      await widget.onApplyTheme(newMode);
      return;
    }

    final view = View.maybeOf(context);
    final platformDark =
        view?.platformDispatcher.platformBrightness == Brightness.dark;
    final targetIsDark = newMode == ThemeMode.dark ||
        (newMode == ThemeMode.system && platformDark);
    final expandOutward = !targetIsDark;

    ui.Image? captured;
    try {
      final boundary = _boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary != null && boundary.hasSize) {
        for (var i = 0; i < 3 && boundary.debugNeedsPaint; i++) {
          WidgetsBinding.instance.scheduleFrame();
          await WidgetsBinding.instance.endOfFrame;
          if (!mounted) return;
        }
        if (boundary.hasSize && !boundary.debugNeedsPaint) {
          final pixelRatio = view?.devicePixelRatio ?? 1.0;
          captured = await boundary.toImage(
            pixelRatio: pixelRatio.clamp(1.0, 1.75),
          );
        }
      }
    } catch (_) {
      captured = null;
    }

    if (!mounted) {
      captured?.dispose();
      return;
    }

    if (captured == null) {
      await widget.onApplyTheme(newMode);
      return;
    }

    final size = MediaQuery.maybeSizeOf(context) ??
        (view != null
            ? view.physicalSize / view.devicePixelRatio
            : const Size(400, 800));
    final resolvedOrigin = origin ?? Offset(size.width - 36, 48);

    final oldSnapshot = _snapshot;
    setState(() {
      _snapshot = captured;
      _origin = resolvedOrigin;
      _expandOutward = expandOutward;
      _isAnimating = true;
    });
    if (oldSnapshot != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        oldSnapshot.dispose();
      });
    }

    try {
      await widget.onApplyTheme(newMode);
      if (!mounted) return;
      await _controller.forward(from: 0.0);
    } finally {
      _clearSnapshot();
    }
  }

  @override
  Widget build(BuildContext context) {
    final childTree = RepaintBoundary(
      key: _boundaryKey,
      child: widget.child,
    );

    return Stack(
      alignment: Alignment.topLeft,
      children: [
        childTree,
        if (_isAnimating && _snapshot != null)
          Positioned.fill(
            child: IgnorePointer(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                  return RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _controller,
                      child: RawImage(
                        image: _snapshot,
                        fit: BoxFit.fill,
                      ),
                      builder: (context, snapshotWidget) {
                        // Sinusoidal ease matching HTML (1 - cos(PI * t)) / 2
                        final eased = 0.5 *
                            (1.0 - math.cos(math.pi * _controller.value));
                        final effectiveT =
                            _expandOutward ? eased : (1.0 - eased);

                        final geometry = _LiquidFrameGeometry.compute(
                          size: size,
                          origin: _origin,
                          t: effectiveT,
                        );

                        return Stack(
                          alignment: Alignment.topLeft,
                          fit: StackFit.expand,
                          children: [
                            ClipPath(
                              clipper: _LiquidSnapshotClipper(
                                geometry: geometry,
                                expandOutward: _expandOutward,
                              ),
                              child: snapshotWidget!,
                            ),
                            CustomPaint(
                              painter: _LiquidInkOverlayPainter(
                                geometry: geometry,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// Precomputed trigonometric samples for the liquid perimeter so frames only
/// evaluate lightweight multiplies instead of N×M per-pixel loops.
class _LiquidTrigTable {
  static const int count = 96;
  static final _LiquidTrigTable instance = _LiquidTrigTable._();

  final List<double> angles;
  final List<double> cosU;
  final List<double> sinU;
  final List<double> sin5U;
  final List<double> cos5U;
  final List<double> sin10U;
  final List<double> cos10U;

  _LiquidTrigTable._()
      : angles = List<double>.filled(count, 0),
        cosU = List<double>.filled(count, 0),
        sinU = List<double>.filled(count, 0),
        sin5U = List<double>.filled(count, 0),
        cos5U = List<double>.filled(count, 0),
        sin10U = List<double>.filled(count, 0),
        cos10U = List<double>.filled(count, 0) {
    for (var i = 0; i < count; i++) {
      final u = (2.0 * math.pi * i) / count;
      angles[i] = u;
      cosU[i] = math.cos(u);
      sinU[i] = math.sin(u);
      sin5U[i] = math.sin(5.0 * u);
      cos5U[i] = math.cos(5.0 * u);
      sin10U[i] = math.sin(10.0 * u);
      cos10U[i] = math.cos(10.0 * u);
    }
  }
}

class _InkFlecksSeed {
  final int angleIndex;
  final double radialDrift;
  final double radius;
  final double phase;
  final bool bright;

  const _InkFlecksSeed({
    required this.angleIndex,
    required this.radialDrift,
    required this.radius,
    required this.phase,
    required this.bright,
  });
}

/// Deterministic 26-particle ink fleck seed table (50% reduced diffusion).
final List<_InkFlecksSeed> _kInkFleckSeeds = List.generate(26, (i) {
  // Deterministic LCG matching HTML seed spirit without allocations per frame.
  final s1 = ((i * 1664525 + 1013904223) & 0xFFFF) / 65535.0;
  final s2 = (((i + 17) * 22695477 + 1) & 0xFFFF) / 65535.0;
  final s3 = (((i + 41) * 1103515245 + 12345) & 0xFFFF) / 65535.0;
  return _InkFlecksSeed(
    angleIndex: (i * 3 + (s1 * 7).round()) % _LiquidTrigTable.count,
    radialDrift: -8.0 + s2 * 24.0,
    radius: 1.1 + math.pow(s3, 2) * 2.1,
    phase: s1 * math.pi * 2.0,
    bright: s2 > 0.42,
  );
});

class _LiquidDropletSpec {
  final Offset center;
  final double radius;
  final Offset? neckAnchor;

  const _LiquidDropletSpec({
    required this.center,
    required this.radius,
    this.neckAnchor,
  });
}

class _LiquidFrameGeometry {
  final Size size;
  final Offset origin;
  final double t;
  final double edgeAlpha;
  final Path strokePath;
  final List<_LiquidDropletSpec> droplets;
  final List<Offset> perimeterPoints;

  const _LiquidFrameGeometry({
    required this.size,
    required this.origin,
    required this.t,
    required this.edgeAlpha,
    required this.strokePath,
    required this.droplets,
    required this.perimeterPoints,
  });

  factory _LiquidFrameGeometry.compute({
    required Size size,
    required Offset origin,
    required double t,
  }) {
    final table = _LiquidTrigTable.instance;
    final clampedT = t.clamp(0.0, 1.0);
    final edgeAlpha = math.min(
      1.0,
      math.min(clampedT * 35.0, (1.0 - clampedT) * 30.0),
    );

    final dxMax = math.max(origin.dx, size.width - origin.dx);
    final dyMax = math.max(origin.dy, size.height - origin.dy);
    final maxRadius = math.sqrt(dxMax * dxMax + dyMax * dyMax) + 42.0;

    final r = maxRadius * clampedT;
    final amp = math.sin(math.pi * clampedT);
    final l = amp * math.min(1.0, r / 155.0);
    final cs = math.cos(3.0 * clampedT);
    final sn = math.sin(3.0 * clampedT);

    // Aim primary elastic arms across the canvas from the toggle origin.
    final centerAng = math.atan2(
      size.height * 0.56 - origin.dy,
      size.width * 0.42 - origin.dx,
    );
    final arm1Ang = centerAng - 0.34 + 0.14 * math.sin(clampedT * 7.0);
    final arm2Ang = centerAng + 0.44 + 0.08 * math.cos(clampedT * 5.0);
    final armRamp = l * (r > 55.0 ? math.min(1.0, (r - 55.0) / 120.0) : 0.0);

    final radii = List<double>.filled(_LiquidTrigTable.count, r);
    final points = List<Offset>.filled(_LiquidTrigTable.count, Offset.zero);

    for (var i = 0; i < _LiquidTrigTable.count; i++) {
      final u = table.angles[i];
      final swirl =
          cs * (0.70 * table.sin5U[i] + 0.32 * table.sin10U[i]) +
          sn * (0.70 * table.cos5U[i] + 0.32 * table.cos10U[i]);

      final rx = origin.dx + r * table.cosU[i];
      final ry = origin.dy + r * table.sinU[i];
      final q = 0.52 * math.sin(rx * 0.022 + ry * 0.008) +
          0.48 * math.cos(rx * 0.013 - ry * 0.011);

      final lobe1 = _smoothLobe(_wrapAngle(u - arm1Ang), 0.36) * 86.0 * armRamp;
      final lobe2 = _smoothLobe(_wrapAngle(u - arm2Ang), 0.31) * 52.0 * armRamp;

      final ri = math.max(
        2.0,
        r + l * (42.0 * swirl + 28.0 * q) + lobe1 + lobe2,
      );
      radii[i] = ri;
      points[i] = Offset(
        origin.dx + ri * table.cosU[i],
        origin.dy + ri * table.sinU[i],
      );
    }

    // Build C1-continuous closed quadratic midpoint spline for the main blob.
    final mainPath = Path();
    if (clampedT > 0.002) {
      final n = points.length;
      final firstMid = _mid(points[n - 1], points[0]);
      mainPath.moveTo(firstMid.dx, firstMid.dy);
      for (var i = 0; i < n; i++) {
        final next = points[(i + 1) % n];
        final mid = _mid(points[i], next);
        mainPath.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
      }
      mainPath.close();
    }

    // Merging / detaching satellite droplets placed safely beyond the rim
    // (never overlapping mainPath so evenOdd clipping stays glitch-free).
    final droplets = <_LiquidDropletSpec>[];
    if (amp > 0.14 && r > 44.0) {
      void addDroplet(double targetAngle, double radius, double extraGap) {
        if (radius < 2.2) return;
        final idx = ((_wrapPositive(targetAngle) / (2 * math.pi)) *
                    _LiquidTrigTable.count)
                .round() %
            _LiquidTrigTable.count;
        final rimR = radii[idx];
        final dist = rimR + radius + 5.0 + extraGap;
        final center = Offset(
          origin.dx + dist * math.cos(targetAngle),
          origin.dy + dist * math.sin(targetAngle),
        );
        // Subtle slime neck bridge while the droplet is close to the rim
        final neckAnchor = extraGap < 24.0
            ? Offset(
                origin.dx + (rimR - 1.5) * math.cos(targetAngle),
                origin.dy + (rimR - 1.5) * math.sin(targetAngle),
              )
            : null;
        droplets.add(
          _LiquidDropletSpec(
            center: center,
            radius: radius,
            neckAnchor: neckAnchor,
          ),
        );
        mainPath.addOval(Rect.fromCircle(center: center, radius: radius));
      }

      addDroplet(
        arm1Ang + 0.15,
        25.0 * amp,
        amp * (18.0 + 18.0 * (0.5 + 0.5 * math.sin(clampedT * 11.0 + 1.0))),
      );
      addDroplet(
        arm2Ang - 0.17,
        16.5 * amp,
        amp * (22.0 + 20.0 * (0.5 + 0.5 * math.cos(clampedT * 12.0))),
      );
      addDroplet(
        centerAng + 0.04,
        12.0 * amp,
        amp * 14.0,
      );
    }

    return _LiquidFrameGeometry(
      size: size,
      origin: origin,
      t: clampedT,
      edgeAlpha: edgeAlpha,
      strokePath: mainPath,
      droplets: droplets,
      perimeterPoints: points,
    );
  }

  static double _smoothLobe(double delta, double halfWidth) {
    final x = delta.abs() / halfWidth;
    if (x >= 1.0) return 0.0;
    final u = 1.0 - x;
    final s = u * u * (3.0 - 2.0 * u);
    return s * s;
  }

  static double _wrapAngle(double a) {
    var v = a;
    while (v > math.pi) {
      v -= 2.0 * math.pi;
    }
    while (v < -math.pi) {
      v += 2.0 * math.pi;
    }
    return v;
  }

  static double _wrapPositive(double a) {
    final twoPi = 2.0 * math.pi;
    final v = a % twoPi;
    return v < 0 ? v + twoPi : v;
  }

  static Offset _mid(Offset a, Offset b) =>
      Offset((a.dx + b.dx) * 0.5, (a.dy + b.dy) * 0.5);
}

class _LiquidSnapshotClipper extends CustomClipper<Path> {
  final _LiquidFrameGeometry geometry;
  final bool expandOutward;

  _LiquidSnapshotClipper({
    required this.geometry,
    required this.expandOutward,
  });

  @override
  Path getClip(Size size) {
    if (expandOutward) {
      // Dark -> Light: keep old Dark snapshot outside the expanding liquid
      // shape using O(1) evenOdd fill rule (no CSG Path.combine overhead).
      return Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
        ..addPath(geometry.strokePath, Offset.zero);
    }

    // Light -> Dark: pull Light snapshot inward toward the toggle button.
    return Path()..addPath(geometry.strokePath, Offset.zero);
  }

  @override
  bool shouldReclip(covariant _LiquidSnapshotClipper oldClipper) {
    return oldClipper.geometry.t != geometry.t ||
        oldClipper.expandOutward != expandOutward ||
        oldClipper.geometry.origin != geometry.origin ||
        oldClipper.geometry.size != geometry.size;
  }
}

class _LiquidInkOverlayPainter extends CustomPainter {
  final _LiquidFrameGeometry geometry;

  const _LiquidInkOverlayPainter({
    required this.geometry,
  });

  static const _rimColors = <Color>[
    Color(0xFFAAFFF5),
    Color(0xFF46BAAC),
    Color(0xFFFFFFFF),
    Color(0xFF64D5E8),
    Color(0xFFE2FFFC),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (geometry.edgeAlpha <= 0.005 || geometry.t <= 0.002 || geometry.t >= 0.998) {
      return;
    }

    final alpha = geometry.edgeAlpha;
    final path = geometry.strokePath;

    // 1) Thin elastic slime neck strands between near droplets & main body
    for (final drop in geometry.droplets) {
      final anchor = drop.neckAnchor;
      if (anchor == null) continue;
      final neckPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = (drop.radius * 0.42).clamp(2.5, 6.5)
        ..color = const Color(0xFF54D3C6).withValues(alpha: 0.24 * alpha);
      canvas.drawLine(anchor, drop.center, neckPaint);
    }

    // 2) Blended ink diffusion at 50% reduced spread/opacity (lightweight strokes)
    final inkAuraPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 15.0
      ..color = const Color(0xFF54D3C6).withValues(alpha: 0.095 * alpha);
    canvas.drawPath(path, inkAuraPaint);

    final inkWashPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 7.0
      ..color = const Color(0xFF7BE8E2).withValues(alpha: 0.17 * alpha);
    canvas.drawPath(path, inkWashPaint);

    // 3) Subtle 50%-reduced ink flecks drifting along the active contour
    final fleckMix = math.min(1.0, math.sin(math.pi * geometry.t) * 1.4);
    if (fleckMix > 0.05 && geometry.perimeterPoints.isNotEmpty) {
      final lightFleckPaint = Paint()
        ..color = const Color(0xFFF6FDFF).withValues(alpha: 0.46 * fleckMix * alpha);
      final tealFleckPaint = Paint()
        ..color = const Color(0xFF92EEE8).withValues(alpha: 0.48 * fleckMix * alpha);

      for (final seed in _kInkFleckSeeds) {
        final basePt = geometry.perimeterPoints[seed.angleIndex];
        final dir = basePt - geometry.origin;
        final len = dir.distance;
        if (len < 24.0) continue;
        final nx = dir.dx / len;
        final ny = dir.dy / len;
        final px = basePt.dx +
            nx * seed.radialDrift +
            2.5 * math.sin(geometry.t * 16.0 + seed.phase);
        final py = basePt.dy + ny * seed.radialDrift + fleckMix * 3.5;

        canvas.drawCircle(
          Offset(px, py),
          seed.radius * fleckMix,
          seed.bright ? lightFleckPaint : tealFleckPaint,
        );
      }
    }

    // 4) Iridescent liquid-glass rim & crisp specular highlight
    final gradientRect = Rect.fromLTWH(
      0,
      0,
      math.max(1.0, size.width),
      math.max(1.0, math.min(size.height, 260.0)),
    );
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.1
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: _rimColors
            .map((c) => c.withValues(alpha: 0.90 * alpha))
            .toList(growable: false),
      ).createShader(gradientRect);
    canvas.drawPath(path, rimPaint);

    canvas.save();
    canvas.translate(0, -2.5);
    final highlightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.0
      ..color = Colors.white.withValues(alpha: 0.56 * alpha);
    canvas.drawPath(path, highlightPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LiquidInkOverlayPainter oldDelegate) {
    return oldDelegate.geometry.t != geometry.t ||
        oldDelegate.geometry.edgeAlpha != geometry.edgeAlpha;
  }
}

/// Computes the global center [Offset] of a widget attached to [key].
Offset? globalCenterOfKey(GlobalKey key) {
  final renderObject = key.currentContext?.findRenderObject();
  if (renderObject is RenderBox && renderObject.hasSize) {
    return renderObject.localToGlobal(
      Offset(renderObject.size.width / 2, renderObject.size.height / 2),
    );
  }
  return null;
}

/// Telegram-style Sun/Moon icon button that triggers [ThemeRevealHost] from
/// its exact screen position.
class ThemeToggleButton extends StatefulWidget {
  const ThemeToggleButton({super.key});

  @override
  State<ThemeToggleButton> createState() => _ThemeToggleButtonState();
}

class _ThemeToggleButtonState extends State<ThemeToggleButton> {
  final GlobalKey _iconKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nextMode = isDark ? ThemeMode.light : ThemeMode.dark;

    return IconButton(
      key: _iconKey,
      tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      onPressed: () {
        final origin = globalCenterOfKey(_iconKey);
        final host = ThemeRevealHost.of(context);
        if (host != null) {
          host.switchTheme(newMode: nextMode, origin: origin);
        }
      },
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (child, anim) => RotationTransition(
          turns: Tween(begin: 0.75, end: 1.0).animate(anim),
          child: FadeTransition(opacity: anim, child: child),
        ),
        child: Icon(
          isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          key: ValueKey(isDark),
        ),
      ),
    );
  }
}
