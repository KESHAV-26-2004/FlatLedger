// Screen for joining an existing villa via invitation ticket.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_logger.dart';
import '../../../providers/join_action_provider.dart';
import '../widgets/villa_entry_hero.dart';

class JoinVillaScreen extends ConsumerStatefulWidget {
  const JoinVillaScreen({
    super.key,
  });

  @override
  ConsumerState<JoinVillaScreen> createState() => _JoinVillaScreenState();
}

class _JoinVillaScreenState extends ConsumerState<JoinVillaScreen> {
  final _codeController = TextEditingController();
  final _codeFocusNode = FocusNode();

  bool _loading = false;
  String? _errorTitle;
  String? _errorDetail;

  @override
  void initState() {
    super.initState();
    _codeFocusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  bool get _hasCode => _codeController.text.trim().isNotEmpty;

  Future<void> _pasteCode() async {
    if (_loading) return;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (!mounted) return;
      final pasted = (data?.text ?? '').trim().toUpperCase();
      if (pasted.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Clipboard is empty. Type your invitation code.'),
          ),
        );
        return;
      }

      _codeController.value = TextEditingValue(
        text: pasted,
        selection: TextSelection.collapsed(offset: pasted.length),
      );
      setState(() {
        _errorTitle = null;
        _errorDetail = null;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to read clipboard. Enter the code manually.'),
        ),
      );
    }
  }

  void _clearCode() {
    _codeController.clear();
    setState(() {
      _errorTitle = null;
      _errorDetail = null;
    });
    _codeFocusNode.requestFocus();
  }

  Future<void> _joinVilla() async {
    if (_loading) return;

    final code = _codeController.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() {
        _errorTitle = 'Enter an invitation code.';
        _errorDetail = null;
      });
      _codeFocusNode.requestFocus();
      return;
    }

    setState(() {
      _loading = true;
      _errorTitle = null;
      _errorDetail = null;
    });

    try {
      await ref.read(joinActionProvider).joinVilla(code);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Join request sent! Waiting for villa owner approval.',
          ),
        ),
      );
      context.pop();
    } catch (e, stack) {
      AppLogger.error('Join villa failed in UI', e, stack);
      if (!mounted) return;

      final rawMessage = e
          .toString()
          .replaceFirst('Exception: ', '')
          .trim();
      final lower = rawMessage.toLowerCase();

      setState(() {
        if (lower.contains('expired')) {
          _errorTitle = 'This invitation has expired.';
          _errorDetail = 'Ask a villa member for a new code.';
        } else if (rawMessage.isEmpty) {
          _errorTitle = 'Unable to send join request.';
          _errorDetail = 'Please check the code and try again.';
        } else {
          _errorTitle = rawMessage;
          _errorDetail = null;
        }
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _switchToCreate() async {
    if (_loading) return;
    if (_hasCode) {
      final ok = await confirmDiscardVillaDraft(
        context,
        hero: Image.asset(
          'assets/invite/villa_invite.webp',
          width: 94,
          height: 94,
          fit: BoxFit.contain,
        ),
        badgeIcon: Icons.close_rounded,
        title: 'Discard invitation code?',
        message:
            'You\u2019ll need to enter the code again.\nThis won\u2019t revoke the invitation.',
        discardLabel: 'Discard code',
      );
      if (!ok || !mounted) return;
    }
    context.pushReplacement('/create-villa');
  }

  @override
  void dispose() {
    _codeFocusNode.removeListener(_onFocusChange);
    _codeFocusNode.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final coral = isDark ? const Color(0xFFF28B8B) : const Color(0xFFD9383A);
    final muted = isDark ? const Color(0xFF9FB0BD) : const Color(0xFF526071);
    final titleColor = isDark ? Colors.white : const Color(0xFF111A21);

    return VillaEntryScaffold(
      title: 'Join Villa',
      subtitle: 'Enter the code from your villa invitation.',
      disableBack: _loading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          VillaEntryHero(
            expandedHeight: 196,
            compactHeight: 96,
            compact: keyboardOpen,
            goldSparkles: true,
            child: Image.asset(
              'assets/invite/villa_invite.webp',
              width: 157,
              fit: BoxFit.contain,
            ),
          ),

          const SizedBox(height: 12),

          _JoinCodeTicket(
            controller: _codeController,
            focusNode: _codeFocusNode,
            enabled: !_loading,
            hasError: _errorTitle != null,
            onChanged: (_) {
              setState(() {
                _errorTitle = null;
                _errorDetail = null;
              });
            },
            onSubmitted: (_) {
              if (_hasCode) _joinVilla();
            },
            onClear: _clearCode,
            onPaste: _pasteCode,
          ),

          const SizedBox(height: 22),

          if (_errorTitle != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: 19,
                          color: coral,
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            _errorTitle!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: coral,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_errorDetail != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _errorDetail!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Need a code?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ask a member to invite\nyou from the People tab.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: muted,
                  ),
                ),
              ],
            ),

          const SizedBox(height: 22),

          VillaEntryPrimaryButton(
            icon: Icons.login_rounded,
            label: 'Join Villa',
            ready: _hasCode,
            loading: _loading,
            onPressed: _hasCode ? _joinVilla : null,
          ),

          const SizedBox(height: 6),

          VillaEntryCrossLink(
            promptText: 'Starting your own?',
            actionText: 'Create a villa',
            onTap: _loading ? null : _switchToCreate,
          ),
        ],
      ),
    );
  }
}

class _JoinCodeTicket extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onPaste;

  static const double _cornerRadius = 24;
  static const double _notchRadius = 12;
  static const double _bottomPanelHeight = 60;

  const _JoinCodeTicket({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.hasError,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.onPaste,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasText = controller.text.isNotEmpty;
    final focused = focusNode.hasFocus;

    final topGradient = isDark
        ? const [Color(0xFF143039), Color(0xFF142930)]
        : const [Color(0xFFDCFAF5), Color(0xFFEFFCFA)];
    final lowerColor = isDark ? const Color(0xFF18232C) : Colors.white;
    final ticketBorderColor = isDark
        ? const Color(0xFF4FD1C5).withValues(alpha: 0.30)
        : const Color(0xFF24A69C).withValues(alpha: 0.28);
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : const Color(0xFF24A69C).withValues(alpha: 0.28);

    final accent = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF188E84);
    final coral = isDark ? const Color(0xFFF28B8B) : const Color(0xFFD9383A);
    final labelColor =
        isDark ? const Color(0xFF7ADAD0) : const Color(0xFF19867D);
    final fieldBg = isDark ? const Color(0xFF121C24) : Colors.white;
    final fieldBorderColor = hasError
        ? coral
        : (focused || hasText)
            ? accent
            : (isDark
                ? Colors.white.withValues(alpha: 0.14)
                : const Color(0xFFD0DFE4));

    final codeLength = controller.text.length;
    final tracking = codeLength > 10 ? 1.5 : 4.2;

    return CustomPaint(
      foregroundPainter: _JoinTicketBorderPainter(
        cornerRadius: _cornerRadius,
        notchRadius: _notchRadius,
        bottomPanelHeight: _bottomPanelHeight,
        borderColor: ticketBorderColor,
        dividerColor: dividerColor,
      ),
      child: ClipPath(
        clipper: const _JoinTicketShapeClipper(
          cornerRadius: _cornerRadius,
          notchRadius: _notchRadius,
          bottomPanelHeight: _bottomPanelHeight,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Upper ticket panel: INVITATION CODE header + editable 62px code field
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: topGradient,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 22,
                        height: 1,
                        color: labelColor.withValues(alpha: 0.35),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'INVITATION CODE',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.8,
                          color: labelColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 22,
                        height: 1,
                        color: labelColor.withValues(alpha: 0.35),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    constraints: const BoxConstraints(minHeight: 62),
                    decoration: BoxDecoration(
                      color: fieldBg,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: fieldBorderColor,
                        width: (hasError || focused || hasText) ? 1.5 : 1,
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: hasText ? 48 : 16,
                            vertical: 8,
                          ),
                          child: TextField(
                            controller: controller,
                            focusNode: focusNode,
                            enabled: enabled,
                            textAlign: TextAlign.center,
                            autocorrect: false,
                            enableSuggestions: false,
                            textCapitalization: TextCapitalization.characters,
                            textInputAction: TextInputAction.done,
                            onChanged: onChanged,
                            onSubmitted: onSubmitted,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              letterSpacing: tracking,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: false,
                              fillColor: Colors.transparent,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 8,
                              ),
                              hintText: 'Enter code',
                              hintStyle: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.2,
                                color: isDark
                                    ? const Color(0xFF8C9CA8)
                                    : const Color(0xFF6B7D89),
                              ),
                            ),
                          ),
                        ),
                        if (hasText && enabled)
                          Positioned(
                            right: 2,
                            child: IconButton(
                              tooltip: 'Clear code',
                              onPressed: onClear,
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              icon: Icon(
                                Icons.cancel_outlined,
                                size: 21,
                                color: isDark
                                    ? const Color(0xFF9FB0BD)
                                    : const Color(0xFF5D707D),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Lower ticket panel: Paste code button (`>= 60px` touch target)
            Material(
              color: lowerColor,
              child: InkWell(
                onTap: enabled ? onPaste : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: _bottomPanelHeight,
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.content_paste_go_rounded,
                            size: 19,
                            color: accent,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Paste code',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Path _buildJoinTicketPath(
  Size size, {
  required double cornerRadius,
  required double notchRadius,
  required double bottomPanelHeight,
}) {
  final w = size.width;
  final h = size.height;
  final splitY = (h - bottomPanelHeight).clamp(
    cornerRadius + notchRadius + 4,
    h - cornerRadius - notchRadius - 4,
  );

  return Path()
    ..moveTo(cornerRadius, 0)
    ..lineTo(w - cornerRadius, 0)
    ..arcToPoint(
      Offset(w, cornerRadius),
      radius: Radius.circular(cornerRadius),
    )
    ..lineTo(w, splitY - notchRadius)
    ..arcToPoint(
      Offset(w, splitY + notchRadius),
      radius: Radius.circular(notchRadius),
      clockwise: false,
    )
    ..lineTo(w, h - cornerRadius)
    ..arcToPoint(
      Offset(w - cornerRadius, h),
      radius: Radius.circular(cornerRadius),
    )
    ..lineTo(cornerRadius, h)
    ..arcToPoint(
      Offset(0, h - cornerRadius),
      radius: Radius.circular(cornerRadius),
    )
    ..lineTo(0, splitY + notchRadius)
    ..arcToPoint(
      Offset(0, splitY - notchRadius),
      radius: Radius.circular(notchRadius),
      clockwise: false,
    )
    ..lineTo(0, cornerRadius)
    ..arcToPoint(
      Offset(cornerRadius, 0),
      radius: Radius.circular(cornerRadius),
    )
    ..close();
}

class _JoinTicketShapeClipper extends CustomClipper<Path> {
  final double cornerRadius;
  final double notchRadius;
  final double bottomPanelHeight;

  const _JoinTicketShapeClipper({
    required this.cornerRadius,
    required this.notchRadius,
    required this.bottomPanelHeight,
  });

  @override
  Path getClip(Size size) => _buildJoinTicketPath(
        size,
        cornerRadius: cornerRadius,
        notchRadius: notchRadius,
        bottomPanelHeight: bottomPanelHeight,
      );

  @override
  bool shouldReclip(covariant _JoinTicketShapeClipper oldClipper) {
    return oldClipper.cornerRadius != cornerRadius ||
        oldClipper.notchRadius != notchRadius ||
        oldClipper.bottomPanelHeight != bottomPanelHeight;
  }
}

class _JoinTicketBorderPainter extends CustomPainter {
  final double cornerRadius;
  final double notchRadius;
  final double bottomPanelHeight;
  final Color borderColor;
  final Color dividerColor;

  const _JoinTicketBorderPainter({
    required this.cornerRadius,
    required this.notchRadius,
    required this.bottomPanelHeight,
    required this.borderColor,
    required this.dividerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildJoinTicketPath(
      size,
      cornerRadius: cornerRadius,
      notchRadius: notchRadius,
      bottomPanelHeight: bottomPanelHeight,
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final splitY = (size.height - bottomPanelHeight).clamp(
      cornerRadius + notchRadius + 4,
      size.height - cornerRadius - notchRadius - 4,
    );
    final dashPaint = Paint()
      ..color = dividerColor
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    const dashWidth = 5.0;
    const dashGap = 5.0;
    final startX = notchRadius + 8;
    final endX = size.width - notchRadius - 8;
    for (var x = startX; x < endX; x += dashWidth + dashGap) {
      canvas.drawLine(
        Offset(x, splitY),
        Offset(math.min(x + dashWidth, endX), splitY),
        dashPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _JoinTicketBorderPainter oldDelegate) {
    return oldDelegate.borderColor != borderColor ||
        oldDelegate.dividerColor != dividerColor ||
        oldDelegate.bottomPanelHeight != bottomPanelHeight;
  }
}
