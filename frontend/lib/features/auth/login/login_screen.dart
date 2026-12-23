import 'dart:async';
import 'package:flatledger/features/help/help_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_logger.dart';
import '../../../providers/auth_provider.dart';
import '../widgets/auth_entry_scaffold.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _loading = false;
  bool _resetting = false;
  int _failures = 0;
  int _loginWait = 0;
  int _resetWait = 0;
  Timer? _clock;

  void _countDown() {
    _clock ??= Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_loginWait > 0) _loginWait--;
        if (_resetWait > 0) _resetWait--;
      });
      if (_loginWait == 0 && _resetWait == 0) {
        timer.cancel();
        _clock = null;
      }
    });
  }

  bool _obscurePassword = true;

  Future<void> _login() async {
    if (_loading || _loginWait > 0 || _resetting) return;
    if (!_formKey.currentState!.validate()) return;
    if (!mounted) return;

    setState(() => _loading = true);

    try {
      await ref
          .read(authControllerProvider)
          .login(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );
    } catch (e, stack) {
      if (mounted && ++_failures >= 3) {
        _loginWait = [5, 10, 20, 40, 60][(_failures - 3).clamp(0, 4)];
        _countDown();
      }
      AppLogger.error('Login failed in UI', e, stack);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to log in. Please try again.')),
      );
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _resetPassword() async {
    if (_loading || _resetting || _resetWait > 0) return;
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter email first')));
      _emailFocus.requestFocus();
      return;
    }

    setState(() => _resetting = true);
    try {
      await ref.read(authControllerProvider).resetPassword(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset email sent')),
      );
    } catch (e, stack) {
      AppLogger.error('Password reset failed in UI', e, stack);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to send reset email. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _resetting = false;
          _resetWait = 60;
        });
        _countDown();
      }
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authNotice = ref.watch(authNoticeProvider);
    if (authNotice != null && authNotice.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final current = ref.read(authNoticeProvider);
        if (current != null && current.isNotEmpty) {
          ref.read(authNoticeProvider.notifier).clear();
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(current)));
        }
      });
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final linkColor =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF0E7C73);

    return AuthEntryScaffold(
      heroAssetPath: 'assets/auth/home.webp',
      heroMaxWidth: 318,
      title: 'Welcome back',
      subtitle: 'Log in to see your shared expenses.',
      formContent: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _emailController,
                focusNode: _emailFocus,
                enabled: !_loading,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                style: const TextStyle(fontSize: 16),
                decoration: buildAuthFieldDecoration(
                  context,
                  icon: Icons.mail_outline_rounded,
                  hintText: 'Email',
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Enter your email address.';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _passwordController,
                focusNode: _passwordFocus,
                enabled: !_loading,
                obscureText: _obscurePassword,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                style: const TextStyle(fontSize: 16),
                decoration: buildAuthFieldDecoration(
                  context,
                  icon: Icons.lock_outline_rounded,
                  hintText: 'Password',
                  suffixIcon: IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    tooltip:
                        _obscurePassword ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 21,
                    ),
                    onPressed: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                  ),
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Enter your password.';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _login(),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: linkColor,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    textStyle: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed:
                      _loading || _resetting || _resetWait > 0
                          ? null
                          : _resetPassword,
                  child: Text(
                    _resetWait > 0
                        ? 'Resend in $_resetWait s'
                        : 'Forgot password?',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              AuthPrimaryCapsuleButton(
                label: _loginWait > 0 ? 'Try again in $_loginWait s' : 'Log in',
                loading: _loading,
                onPressed: _loginWait > 0 || _resetting ? null : _login,
              ),
              const SizedBox(height: 10),
              AuthBottomCrossLink(
                promptText: 'New to FlatLedger?',
                actionText: 'Create account',
                onTap: _loading ? null : () => context.push('/signup'),
              ),
              const HelpLinks(),
            ],
          ),
        ),
      ),
    );
  }
}
