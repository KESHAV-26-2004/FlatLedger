import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/utils/date_utils.dart';
import '../../../../models/invitation_model.dart';

/// Active invite ticket card matching the Invite-1 / Invite-2 reference specs:
/// - Tilted transparent WebP envelope perched above the top edge with soft glow
/// - Asymmetric 21-curve CustomPainter teal waves matching waves_dark / waves_light
/// - 23px rounded outer corners + 12px semicircular side notches at divider
/// - Dashed horizontal divider + Copy code & Share equal-width 48px capsule CTAs
class InviteTicketCard extends StatelessWidget {
  final InvitationModel invite;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback? onRevoke;

  const InviteTicketCard({
    super.key,
    required this.invite,
    required this.onCopy,
    required this.onShare,
    this.onRevoke,
  });

  static const double _cornerRadius = 23;
  static const double _notchRadius = 12;
  static const double _bottomPanelHeight = 86;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;

    final topGradient = isDark
        ? const [Color(0xFF143039), Color(0xFF142930)]
        : const [Color(0xFFDCFAF5), Color(0xFFEFFCFA)];
    final lowerColor = isDark ? const Color(0xFF18232C) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF4FD1C5).withValues(alpha: 0.28)
        : const Color(0xFF24A69C).withValues(alpha: 0.25);
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : const Color(0xFF24A69C).withValues(alpha: 0.28);
    final waveColor =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF24A69C);
    final labelColor =
        isDark ? const Color(0xFF7ADAD0) : const Color(0xFF19867D);
    final codeColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final metaColor =
        isDark ? const Color(0xFFA0AEC0) : const Color(0xFF526071);

    final expiryLabel = AppDateUtils.formatRelativeDateTime(invite.expiresAt);

    return Column(
      children: [
        // Top space for floating tilted envelope (-23px offset)
        Padding(
          padding: const EdgeInsets.only(top: 28),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  return CustomPaint(
                    foregroundPainter: _TicketBorderPainter(
                      cornerRadius: _cornerRadius,
                      notchRadius: _notchRadius,
                      bottomPanelHeight: _bottomPanelHeight,
                      borderColor: borderColor,
                      dividerColor: dividerColor,
                    ),
                    child: ClipPath(
                      clipper: const _TicketShapeClipper(
                        cornerRadius: _cornerRadius,
                        notchRadius: _notchRadius,
                        bottomPanelHeight: _bottomPanelHeight,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Upper section (~144px)
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 144),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: topGradient,
                                      ),
                                    ),
                                  ),
                                ),
                                // Soft mint glow behind envelope
                                Positioned(
                                  top: -36,
                                  left: 0,
                                  right: 0,
                                  child: Center(
                                    child: Container(
                                      width: 150,
                                      height: 90,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: RadialGradient(
                                          colors: [
                                            waveColor.withValues(
                                              alpha: isDark ? 0.28 : 0.35,
                                            ),
                                            waveColor.withValues(alpha: 0.0),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // Symmetric wave ribbons matching SVG
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  height: 102,
                                  child: CustomPaint(
                                    painter: _InviteWavesPainter(
                                      waveColor: waveColor,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    32,
                                    20,
                                    16,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        "INVITE CODE",
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 2.1,
                                          color: labelColor,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: SelectableText(
                                          invite.token,
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: 33,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 4.0,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                            color: codeColor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        alignment: WrapAlignment.center,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 8,
                                        runSpacing: 4,
                                        children: [
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.people_outline_rounded,
                                                size: 15,
                                                color: metaColor,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                "${invite.usedCount} of ${invite.maxUses} uses",
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w500,
                                                  color: metaColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            "•",
                                            style: TextStyle(color: metaColor),
                                          ),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.access_time_rounded,
                                                size: 15,
                                                color: metaColor,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                "Expires $expiryLabel",
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w500,
                                                  color: metaColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Lower panel (86px)
                          Container(
                            height: _bottomPanelHeight,
                            color: lowerColor,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 16,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 48,
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size.fromHeight(48),
                                        shape: const StadiumBorder(),
                                        side: BorderSide(color: borderColor),
                                      ),
                                      icon: const Icon(
                                        Icons.copy_rounded,
                                        size: 18,
                                      ),
                                      label: const Text(
                                        "Copy code",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      onPressed: onCopy,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: SizedBox(
                                    height: 48,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size.fromHeight(48),
                                        shape: const StadiumBorder(),
                                        backgroundColor: scheme.primary,
                                        foregroundColor: scheme.onPrimary,
                                      ),
                                      icon: const Icon(
                                        Icons.share_rounded,
                                        size: 18,
                                      ),
                                      label: const Text(
                                        "Share",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      onPressed: onShare,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              // Floating envelope artwork (46px wide, -7deg, offset -23px)
              Positioned(
                top: -23,
                child: IgnorePointer(
                  child: Transform.rotate(
                    angle: -7 * math.pi / 180,
                    child: Image.asset(
                      'assets/invite/invite_envelope.webp',
                      width: 46,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: scheme.primary,
                        ),
                        child: Icon(
                          Icons.mark_email_read_rounded,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (onRevoke != null) ...[
          const SizedBox(height: 10),
          TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size(140, 48),
            ),
            icon: Icon(
              Icons.cancel_outlined,
              size: 18,
              color: isDark ? scheme.error : Colors.red.shade700,
            ),
            label: Text(
              "Revoke invite",
              style: TextStyle(
                color: isDark ? scheme.error : Colors.red.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: onRevoke,
          ),
        ],
      ],
    );
  }
}

Path _buildTicketPath(
  Size size, {
  required double cornerRadius,
  required double notchRadius,
  required double bottomPanelHeight,
}) {
  final outer = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(cornerRadius),
      ),
    );

  final dividerY = math.max(cornerRadius + notchRadius, size.height - bottomPanelHeight);
  final notches = Path()
    ..addOval(
      Rect.fromCircle(center: Offset(0, dividerY), radius: notchRadius),
    )
    ..addOval(
      Rect.fromCircle(center: Offset(size.width, dividerY), radius: notchRadius),
    );

  return Path.combine(PathOperation.difference, outer, notches);
}

class _TicketShapeClipper extends CustomClipper<Path> {
  final double cornerRadius;
  final double notchRadius;
  final double bottomPanelHeight;

  const _TicketShapeClipper({
    required this.cornerRadius,
    required this.notchRadius,
    required this.bottomPanelHeight,
  });

  @override
  Path getClip(Size size) => _buildTicketPath(
        size,
        cornerRadius: cornerRadius,
        notchRadius: notchRadius,
        bottomPanelHeight: bottomPanelHeight,
      );

  @override
  bool shouldReclip(covariant _TicketShapeClipper oldClipper) =>
      oldClipper.cornerRadius != cornerRadius ||
      oldClipper.notchRadius != notchRadius ||
      oldClipper.bottomPanelHeight != bottomPanelHeight;
}

class _TicketBorderPainter extends CustomPainter {
  final double cornerRadius;
  final double notchRadius;
  final double bottomPanelHeight;
  final Color borderColor;
  final Color dividerColor;

  const _TicketBorderPainter({
    required this.cornerRadius,
    required this.notchRadius,
    required this.bottomPanelHeight,
    required this.borderColor,
    required this.dividerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final borderPath = _buildTicketPath(
      size,
      cornerRadius: cornerRadius,
      notchRadius: notchRadius,
      bottomPanelHeight: bottomPanelHeight,
    );

    canvas.drawPath(
      borderPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = borderColor,
    );

    // Dashed horizontal divider between notches
    final y = size.height - bottomPanelHeight;
    final startX = notchRadius + 6;
    final endX = size.width - notchRadius - 6;
    final dashPaint = Paint()
      ..color = dividerColor
      ..strokeWidth = 1.2;

    const dashWidth = 5.0;
    const dashSpace = 4.0;
    var x = startX;
    while (x < endX) {
      final segEnd = math.min(x + dashWidth, endX);
      canvas.drawLine(Offset(x, y), Offset(segEnd, y), dashPaint);
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _TicketBorderPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor ||
      oldDelegate.dividerColor != dividerColor ||
      oldDelegate.bottomPanelHeight != bottomPanelHeight;
}

/// Reproduces the 21 symmetric cubic Bezier wave lines from waves_dark.svg &
/// waves_light.svg natively with zero runtime SVG dependencies.
class _InviteWavesPainter extends CustomPainter {
  final Color waveColor;

  const _InviteWavesPainter({required this.waveColor});

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / 350.0;
    final scaleY = size.height / 102.0;

    void drawWaveGroup(bool mirrored) {
      canvas.save();
      if (mirrored) {
        canvas.translate(size.width, 0);
        canvas.scale(-1, 1);
      }

      for (var i = 0; i < 21; i++) {
        final yStart = (2.0 + 3.7 * i) * scaleY;
        final cy1 = (8.0 + 3.0 * i) * scaleY;
        final cy2 = (92.0 - 2.3 * i) * scaleY;
        final yEnd = (44.0 - 2.0 * i) * scaleY;
        final opacity = 0.130 + 0.008 * i;

        final path = Path()
          ..moveTo(-8 * scaleX, yStart)
          ..cubicTo(
            26 * scaleX,
            cy1,
            34 * scaleX,
            cy2,
            98 * scaleX,
            yEnd,
          );

        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.82
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              waveColor.withValues(alpha: opacity),
              waveColor.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(0, 0, 98 * scaleX, size.height));

        canvas.drawPath(path, paint);
      }
      canvas.restore();
    }

    drawWaveGroup(false);
    drawWaveGroup(true);
  }

  @override
  bool shouldRepaint(covariant _InviteWavesPainter oldDelegate) =>
      oldDelegate.waveColor != waveColor;
}
