import 'package:flatledger/features/help/help_screen.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../features/auth/widgets/auth_entry_scaffold.dart';
import '../../services/api_client.dart';

bool isServerUnavailableError(Object error) {
  return error is ApiException && error.code == 'SERVER_UNAVAILABLE';
}

enum _RetryPhase {
  idle,
  reconnecting,
  failed,
}

/// Redesigned connection error view matching Dark-0..2 / Light-0..2 mockups:
/// - Signal badge above transparent `retry.webp` illustration + wave backdrop
/// - Two faint expanding teal Wi-Fi rings & button spinner while reconnecting
/// - Single-flight guard disabling repeat taps while backend check runs
/// - Accessible live-region updates and reduced-motion support
class ServerUnavailableView extends StatefulWidget {
  final VoidCallback? onRetry;
  final Future<bool> Function()? onReconnect;
  final String? title;
  final String? message;

  const ServerUnavailableView({
    super.key,
    this.onRetry,
    this.onReconnect,
    this.title,
    this.message,
  });

  @override
  State<ServerUnavailableView> createState() => _ServerUnavailableViewState();
}

class _ServerUnavailableViewState extends State<ServerUnavailableView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ringController;
  _RetryPhase _phase = _RetryPhase.idle;
  bool _inFlight = false;

  @override
  void initState() {
    super.initState();
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );
  }

  @override
  void dispose() {
    _ringController.dispose();
    super.dispose();
  }

  void _syncRingAnimation(bool reduceMotion) {
    if (_phase == _RetryPhase.reconnecting && !reduceMotion) {
      if (!_ringController.isAnimating) {
        _ringController.repeat();
      }
    } else if (_ringController.isAnimating) {
      _ringController.stop();
      _ringController.reset();
    }
  }

  Future<void> _handleTryAgain() async {
    if (_inFlight) return;
    if (widget.onReconnect == null) {
      widget.onRetry?.call();
      return;
    }

    _inFlight = true;
    setState(() => _phase = _RetryPhase.reconnecting);

    var ok = false;
    try {
      ok = await widget.onReconnect!();
    } catch (_) {
      ok = false;
    } finally {
      _inFlight = false;
    }

    if (!mounted) return;
    if (!ok) {
      setState(() => _phase = _RetryPhase.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    _syncRingAnimation(disableAnim);

    final isReconnecting = _phase == _RetryPhase.reconnecting;
    final isFailed = _phase == _RetryPhase.failed;

    final headingColor = isDark ? Colors.white : const Color(0xFF111A21);
    final bodyColor =
        isDark ? const Color(0xFF9FB0BD) : const Color(0xFF556573);
    final primaryFill =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF38B2AC);
    const primaryInk = Color(0xFF0B1E20);

    final String titleText;
    final String bodyText;
    if (isReconnecting) {
      titleText = 'Trying to reconnect';
      bodyText = 'We’re checking whether FlatLedger is available again.';
    } else if (isFailed) {
      titleText = 'Still can’t connect';
      bodyText =
          'If your internet is working, FlatLedger may be unavailable. Try again shortly.';
    } else {
      titleText = widget.title ?? 'Can’t reach FlatLedger';
      bodyText =
          widget.message ??
          'Check your internet connection and try again in a moment.';
    }

    final hasAction = widget.onReconnect != null || widget.onRetry != null;

    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final hasBoundedHeight =
              constraints.maxHeight.isFinite && constraints.maxHeight > 0;
          final availableH = hasBoundedHeight ? constraints.maxHeight : 620.0;
          final shortViewport = availableH < 560;
          final artWidth = math.min(
            316.0,
            math.max(180.0, constraints.maxWidth - 44),
          );
          final stageHeight = shortViewport
              ? (availableH * 0.28).clamp(130.0, 185.0)
              : (availableH * 0.34).clamp(185.0, 232.0);

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 600,
                  minHeight: hasBoundedHeight
                      ? math.max(0.0, constraints.maxHeight - 36)
                      : 0.0,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Signal indicator above artwork
                    SizedBox(
                      height: 92,
                      child: Center(
                        child: _SignalStatusBadge(
                          reconnecting: isReconnecting,
                          reduceMotion: disableAnim,
                          ringAnimation: _ringController,
                        ),
                      ),
                    ),

                    SizedBox(height: shortViewport ? 4 : 8),

                    // Decorative illustration + faint mint waves
                    SizedBox(
                      height: stageHeight,
                      child: ExcludeSemantics(
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              left: -22,
                              right: -22,
                              top: -12,
                              bottom: -8,
                              child: CustomPaint(
                                painter: AuthStageBackdropPainter(
                                  isDark: isDark,
                                  showWaveAndGlints: true,
                                  showGlints: false,
                                  waveTopRatio: 0.14,
                                ),
                              ),
                            ),
                            Image.asset(
                              'assets/auth/retry.webp',
                              width: artWidth,
                              height: stageHeight - 6,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.cloud_off_rounded,
                                size: 72,
                                color: primaryFill.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: shortViewport ? 14 : 20),

                    // Status copy announced cleanly to screen readers
                    Semantics(
                      liveRegion: true,
                      container: true,
                      child: Column(
                        children: [
                          Text(
                            titleText,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              height: 1.18,
                              color: headingColor,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 330),
                              child: Text(
                                bodyText,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  height: 1.42,
                                  color: bodyColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (hasAction) ...[
                      SizedBox(height: shortViewport ? 22 : 30),
                      SizedBox(
                        width: double.infinity,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 55),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isReconnecting
                                  ? primaryFill.withValues(
                                      alpha: isDark ? 0.82 : 0.86,
                                    )
                                  : primaryFill,
                              foregroundColor: primaryInk,
                              disabledBackgroundColor: primaryFill.withValues(
                                alpha: isDark ? 0.82 : 0.86,
                              ),
                              disabledForegroundColor: primaryInk,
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
                            onPressed: isReconnecting ? null : _handleTryAgain,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (isReconnecting)
                                  disableAnim
                                      ? const Icon(
                                          Icons.sync_rounded,
                                          size: 20,
                                          color: primaryInk,
                                        )
                                      : SizedBox(
                                          width: 19,
                                          height: 19,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: primaryInk,
                                          ),
                                        )
                                else
                                  const Icon(
                                    Icons.refresh_rounded,
                                    size: 21,
                                    color: primaryInk,
                                  ),
                                const SizedBox(width: 9),
                                Flexible(
                                  child: Text(
                                    isReconnecting
                                        ? 'Reconnecting…'
                                        : 'Try again',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                    const HelpLinks(supportOnly: true),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SignalStatusBadge extends StatelessWidget {
  final bool reconnecting;
  final bool reduceMotion;
  final Animation<double> ringAnimation;

  const _SignalStatusBadge({
    required this.reconnecting,
    required this.reduceMotion,
    required this.ringAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final teal = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF2AA79B);
    final amber = isDark ? const Color(0xFFED8936) : const Color(0xFFC26410);

    final circleBg = reconnecting
        ? teal.withValues(alpha: isDark ? 0.14 : 0.10)
        : amber.withValues(alpha: isDark ? 0.14 : 0.10);
    final circleBorder = reconnecting
        ? teal.withValues(alpha: isDark ? 0.72 : 0.78)
        : amber.withValues(alpha: isDark ? 0.34 : 0.28);

    return ExcludeSemantics(
      child: SizedBox(
        width: 96,
        height: 92,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (reconnecting)
              Positioned.fill(
                child: reduceMotion
                    ? CustomPaint(
                        painter: _ExpandingSignalRingsPainter(
                          progress: 0.45,
                          color: teal,
                          staticMode: true,
                        ),
                      )
                    : AnimatedBuilder(
                        animation: ringAnimation,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: _ExpandingSignalRingsPainter(
                              progress: ringAnimation.value,
                              color: teal,
                              staticMode: false,
                            ),
                          );
                        },
                      ),
              ),
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: circleBg,
                border: Border.all(color: circleBorder, width: 1.2),
              ),
              child: Icon(
                reconnecting ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                size: 24,
                color: reconnecting ? teal : amber,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpandingSignalRingsPainter extends CustomPainter {
  final double progress;
  final Color color;
  final bool staticMode;

  const _ExpandingSignalRingsPainter({
    required this.progress,
    required this.color,
    required this.staticMode,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    if (staticMode) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = color.withValues(alpha: 0.24);
      canvas.drawCircle(center, 39.0, paint);
      return;
    }

    for (var i = 0; i < 2; i++) {
      final p = (progress + i * 0.5) % 1.0;
      final radius = 26.0 + p * 22.0;
      final fade = (1.0 - p);
      final alpha = 0.34 * fade * fade;
      if (alpha <= 0.01) continue;

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..color = color.withValues(alpha: alpha);
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ExpandingSignalRingsPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.staticMode != staticMode;
  }
}

/// Temporary pill banner shown briefly when reconnection restores dashboard/villa data.
class BackOnlinePill extends StatelessWidget {
  const BackOnlinePill({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1A232D) : Colors.white;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFD6E2E7);
    final checkColor =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF2AA79B);
    final textColor = isDark ? Colors.white : const Color(0xFF111A21);

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.10),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 20,
              color: checkColor,
            ),
            const SizedBox(width: 9),
            Text(
              'Back online',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
