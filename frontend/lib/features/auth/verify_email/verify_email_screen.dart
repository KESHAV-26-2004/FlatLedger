import 'dart:async';
import 'package:flatledger/features/help/help_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/app_logger.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/current_user_provider.dart';
import '../widgets/auth_entry_scaffold.dart';

enum _VerifyStatus { initial, resent, pending }

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  Timer? _clock;
  int _previousWait = 0;
  int get _wait {
    final controller = ref.read(authControllerProvider);
    if (controller.verificationUid != FirebaseAuth.instance.currentUser?.uid) {
      return 0;
    }
    return ((controller.nextVerification
                    ?.difference(DateTime.now())
                    .inMilliseconds ??
                0) /
            1000)
        .ceil();
  }

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      final remaining = _wait;
      if (remaining > 0 || _previousWait > 0) setState(() {});
      _previousWait = remaining > 0 ? remaining : 0;
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  bool _checking = false;
  bool _resending = false;
  bool _switchingAccount = false;
  _VerifyStatus _status = _VerifyStatus.initial;

  bool get _isBusy => _checking || _resending || _switchingAccount;

  Future<void> _checkVerification() async {
    if (_isBusy) return;
    final expectedUid = FirebaseAuth.instance.currentUser?.uid;

    setState(() => _checking = true);
    try {
      final verified =
          await ref.read(authControllerProvider).checkVerification();
      if (!mounted) return;

      // Ensure account didn't change mid-flight.
      final currentUid = FirebaseAuth.instance.currentUser?.uid;
      if (expectedUid != null && currentUid != expectedUid) return;

      if (verified) {
        ref.invalidate(currentUserProvider);
        context.go('/dashboard');
      } else {
        setState(() => _status = _VerifyStatus.pending);
      }
    } catch (e, stack) {
      AppLogger.error('Check verification failed in UI', e, stack);
      if (!mounted) return;
      final message = _safeAuthMessage(
        e,
        fallback: 'Unable to check verification status. Please try again.',
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _checking = false);
      }
    }
  }

  Future<void> _resendEmail() async {
    if (_isBusy) return;
    final expectedUid = FirebaseAuth.instance.currentUser?.uid;

    setState(() => _resending = true);
    try {
      await ref.read(authControllerProvider).resendVerification();
      if (!mounted) return;

      final currentUid = FirebaseAuth.instance.currentUser?.uid;
      if (expectedUid != null && currentUid != expectedUid) return;

      setState(() => _status = _VerifyStatus.resent);
    } catch (e, stack) {
      AppLogger.error('Resend verification failed in UI', e, stack);
      if (!mounted) return;
      final message = _safeAuthMessage(
        e,
        fallback: 'Unable to send verification email. Please try again.',
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _resending = false);
      }
    }
  }

  Future<void> _useAnotherAccount() async {
    if (_isBusy) return;
    setState(() => _switchingAccount = true);
    try {
      await ref.read(authControllerProvider).logout();
      if (!mounted) return;
      context.go('/login');
    } catch (e, stack) {
      AppLogger.error('Switch account logout failed in UI', e, stack);
      if (!mounted) return;
      setState(() => _switchingAccount = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to switch accounts. Please try again.'),
        ),
      );
    }
  }

  String _safeAuthMessage(Object error, {required String fallback}) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'too-many-requests':
          return 'Too many requests. Please wait a moment before trying again.';
        case 'network-request-failed':
          return 'Network error. Check your connection and try again.';
        default:
          return fallback;
      }
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final authUser = ref.watch(authStateProvider).asData?.value;
    final email =
        (authUser?.email ??
                ref.watch(authControllerProvider).currentEmail ??
                '')
            .trim();

    final mutedText =
        isDark ? const Color(0xFF9BAAB7) : const Color(0xFF556573);
    final emailColor = isDark ? Colors.white : const Color(0xFF111A21);
    final switchColor =
        isDark ? const Color(0xFFAAB8C5) : const Color(0xFF475765);

    return AuthEntryScaffold(
      heroAssetPath: 'assets/auth/verify_email.webp',
      heroMaxWidth: 314,
      centerHeader: true,
      title: 'Verify your email',
      headerExtra: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 10),
          Text(
            'Open the link we sent to',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, height: 1.35, color: mutedText),
          ),
          if (email.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              email,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: emailColor,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            'Then come back here to continue.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, height: 1.35, color: mutedText),
          ),
        ],
      ),
      formContent: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            container: true,
            child: AnimatedSwitcher(
              duration:
                  disableAnim
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _VerifyStatusCard(key: ValueKey(_status), status: _status),
            ),
          ),

          const SizedBox(height: 22),

          AuthPrimaryCapsuleButton(
            label:
                _status == _VerifyStatus.pending
                    ? 'Check again'
                    : 'I’ve verified my email',
            trailingIcon:
                _status == _VerifyStatus.pending
                    ? Icons.refresh_rounded
                    : Icons.arrow_forward_rounded,
            loading: _checking,
            onPressed: _isBusy ? null : _checkVerification,
          ),

          const SizedBox(height: 12),

          _VerifyOutlinedCapsuleButton(
            label:
                _wait > 0 ? 'Resend in $_wait s' : 'Resend verification email',
            icon: Icons.send_outlined,
            loading: _resending,
            onPressed: _isBusy || _wait > 0 ? null : _resendEmail,
          ),

          const SizedBox(height: 8),

          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: switchColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onPressed: _isBusy ? null : _useAnotherAccount,
                child: const Text('Use another account'),
              ),
            ),
          ),
          const HelpLinks(supportOnly: true),
        ],
      ),
    );
  }
}

class _VerifyStatusCard extends StatelessWidget {
  final _VerifyStatus status;

  const _VerifyStatusCard({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    late final Color accentColor;
    late final Color cardBg;
    late final Color borderColor;
    late final Color circleBg;
    late final IconData icon;
    late final String title;
    late final String detail;

    switch (status) {
      case _VerifyStatus.initial:
        accentColor = isDark ? AppColors.secondary : const Color(0xFF2B6CB0);
        cardBg = isDark ? const Color(0xFF1D2631) : const Color(0xFFF6F9FC);
        borderColor =
            isDark ? const Color(0xFF2E3B4A) : const Color(0xFFDCE5EC);
        circleBg = accentColor.withValues(alpha: isDark ? 0.16 : 0.12);
        icon = Icons.mark_email_unread_outlined;
        title = 'Can’t find the email?';
        detail = 'Check your Spam, Junk or Trash folder.';
      case _VerifyStatus.resent:
        accentColor = isDark ? AppColors.primary : const Color(0xFF0E8E84);
        cardBg = isDark ? const Color(0xFF142A2F) : const Color(0xFFECF9F7);
        borderColor = accentColor.withValues(alpha: isDark ? 0.36 : 0.34);
        circleBg = accentColor.withValues(alpha: isDark ? 0.18 : 0.14);
        icon = Icons.mark_email_read_outlined;
        title = 'New verification email sent';
        detail = 'Open the link in the latest email.';
      case _VerifyStatus.pending:
        accentColor = isDark ? AppColors.warning : const Color(0xFFC26410);
        cardBg = isDark ? const Color(0xFF24201E) : const Color(0xFFFDF5EE);
        borderColor = accentColor.withValues(alpha: isDark ? 0.42 : 0.38);
        circleBg = accentColor.withValues(alpha: isDark ? 0.18 : 0.14);
        icon = Icons.schedule_rounded;
        title = 'Email not verified yet';
        detail = 'Open the link, then check again here.';
    }

    final titleColor = isDark ? Colors.white : const Color(0xFF111A21);
    final detailColor =
        isDark ? const Color(0xFF9FB0BD) : const Color(0xFF556573);

    return Container(
      constraints: const BoxConstraints(minHeight: 80),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(shape: BoxShape.circle, color: circleBg),
            child: Icon(icon, size: 22, color: accentColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.32,
                    color: detailColor,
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

class _VerifyOutlinedCapsuleButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool loading;
  final VoidCallback? onPressed;

  const _VerifyOutlinedCapsuleButton({
    required this.label,
    required this.icon,
    required this.loading,
    required this.onPressed,
  });

  @override
  State<_VerifyOutlinedCapsuleButton> createState() =>
      _VerifyOutlinedCapsuleButtonState();
}

class _VerifyOutlinedCapsuleButtonState
    extends State<_VerifyOutlinedCapsuleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final labelColor =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF0E7C73);
    final borderColor =
        isDark ? const Color(0xFF394652) : const Color(0xFFC8D5DC);

    return AnimatedScale(
      scale: _pressed && !disableAnim ? 0.97 : 1.0,
      duration: disableAnim ? Duration.zero : const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      child: GestureDetector(
        onTapDown:
            widget.loading || widget.onPressed == null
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
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: labelColor,
                side: BorderSide(color: borderColor, width: 1.2),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: widget.loading ? null : widget.onPressed,
              child:
                  widget.loading
                      ? SizedBox(
                        width: 21,
                        height: 21,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: labelColor,
                        ),
                      )
                      : Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(widget.icon, size: 19),
                          const SizedBox(width: 9),
                          Flexible(
                            child: Text(
                              widget.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
            ),
          ),
        ),
      ),
    );
  }
}
