import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/app_status_banner.dart';
import '../../auth/widgets/auth_entry_scaffold.dart';

/// Empty-villa welcome dashboard shown only after [userVillasProvider] returns
/// an empty list and there are no pending join requests.
class EmptyVillaDashboard extends StatelessWidget {
  final String displayName;
  final bool isReadOnly;
  final Future<void> Function() onRefresh;
  final VoidCallback onCreateVilla;
  final VoidCallback onJoinVilla;

  const EmptyVillaDashboard({
    super.key,
    required this.displayName,
    required this.isReadOnly,
    required this.onRefresh,
    required this.onCreateVilla,
    required this.onJoinVilla,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trimmedName = displayName.trim();
    final greeting =
        trimmedName.isEmpty ? 'Welcome' : 'Welcome, $trimmedName';

    final headingColor = isDark ? Colors.white : const Color(0xFF111A21);
    final bodyColor =
        isDark ? const Color(0xFF9FB0BD) : const Color(0xFF556573);
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFDCE5EC);
    final primaryFill =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF38B2AC);
    const primaryInk = Color(0xFF0B1E20);
    final joinColor =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF0E7C73);
    final outlineColor =
        isDark ? const Color(0xFF3A4856) : const Color(0xFFC5D2D9);

    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final shortViewport = constraints.maxHeight < 650;
          final artWidth = math.min(
            316.0,
            constraints.maxWidth - 44,
          );
          final stageHeight = shortViewport
              ? (constraints.maxHeight * 0.25).clamp(132.0, 190.0)
              : (constraints.maxHeight * 0.31).clamp(190.0, 260.0);

          return RefreshIndicator(
            onRefresh: onRefresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 10, 22, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const MaintenanceBanner(),

                        Text(
                          greeting,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            height: 1.18,
                            color: headingColor,
                          ),
                        ),

                        SizedBox(height: shortViewport ? 12 : 20),

                        // Centered illustration over edge-to-edge mint wave + glints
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
                                  top: 0,
                                  bottom: 0,
                                  child: CustomPaint(
                                    painter: AuthStageBackdropPainter(
                                      isDark: isDark,
                                      showWaveAndGlints: true,
                                      waveTopRatio: 0.16,
                                    ),
                                  ),
                                ),
                                Image.asset(
                                  'assets/villas/first_villa.webp',
                                  width: artWidth,
                                  height: stageHeight - 8,
                                  fit: BoxFit.contain,
                                ),
                              ],
                            ),
                          ),
                        ),

                        SizedBox(height: shortViewport ? 14 : 22),

                        Text(
                          'Let’s get you settled in',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            height: 1.2,
                            color: headingColor,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 330),
                            child: Text(
                              'A villa is where you and your flatmates split bills and track who owes what.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15.5,
                                height: 23 / 15.5,
                                color: bodyColor,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),
                        const Spacer(),

                        // Primary Create Villa capsule (>= 54px)
                        _PressScaleCapsule(
                          enabled: !isReadOnly,
                          child: SizedBox(
                            width: double.infinity,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 54),
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryFill,
                                  foregroundColor: primaryInk,
                                  disabledBackgroundColor:
                                      primaryFill.withValues(alpha: 0.50),
                                  disabledForegroundColor:
                                      primaryInk.withValues(alpha: 0.65),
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
                                icon: const Icon(Icons.add_rounded, size: 22),
                                label: const Text('Create Villa'),
                                onPressed: isReadOnly ? null : onCreateVilla,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Divider closely above Join Villa
                        Row(
                          children: [
                            Expanded(
                              child: Divider(
                                height: 1,
                                thickness: 1,
                                color: dividerColor,
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              child: Text(
                                'Have an invite code?',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: bodyColor,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(
                                height: 1,
                                thickness: 1,
                                color: dividerColor,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Secondary Join Villa capsule (>= 54px)
                        _PressScaleCapsule(
                          enabled: !isReadOnly,
                          child: SizedBox(
                            width: double.infinity,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 54),
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: joinColor,
                                  side: BorderSide(
                                    color: outlineColor,
                                    width: 1.2,
                                  ),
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
                                icon: const Icon(Icons.link_rounded, size: 20),
                                label: const Text('Join Villa'),
                                onPressed: isReadOnly ? null : onJoinVilla,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PressScaleCapsule extends StatefulWidget {
  final bool enabled;
  final Widget child;

  const _PressScaleCapsule({
    required this.enabled,
    required this.child,
  });

  @override
  State<_PressScaleCapsule> createState() => _PressScaleCapsuleState();
}

class _PressScaleCapsuleState extends State<_PressScaleCapsule> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    return AnimatedScale(
      scale: _pressed && !disableAnim ? 0.97 : 1.0,
      duration:
          disableAnim ? Duration.zero : const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      child: GestureDetector(
        onTapDown: widget.enabled
            ? (_) => setState(() => _pressed = true)
            : null,
        onTapUp: (_) {
          if (_pressed) setState(() => _pressed = false);
        },
        onTapCancel: () {
          if (_pressed) setState(() => _pressed = false);
        },
        child: widget.child,
      ),
    );
  }
}
