import 'package:flatledger/features/help/help_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_logger.dart';
import '../../../providers/auth_provider.dart';
import '../widgets/auth_entry_scaffold.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _loading = false;
  bool _obscurePassword = true;

  Future<void> _signup() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;
    if (!mounted) return;

    setState(() => _loading = true);

    try {
      await ref.read(authControllerProvider).signup(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );

      if (!mounted) return;
      context.go('/verify-email');
    } catch (e, stack) {
      AppLogger.error('Signup failed in UI', e, stack);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to create account. Please try again.'),
        ),
      );
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthEntryScaffold(
      heroAssetPath: 'assets/auth/move.webp',
      heroMaxWidth: 309,
      title: 'Create account',
      subtitle: 'Start splitting bills with your flatmates.',
      formContent: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                focusNode: _nameFocus,
                enabled: !_loading,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                style: const TextStyle(fontSize: 16),
                decoration: buildAuthFieldDecoration(
                  context,
                  icon: Icons.person_outline_rounded,
                  hintText: 'Name',
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Enter your name.';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _emailFocus.requestFocus(),
              ),
              const SizedBox(height: 14),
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
                autofillHints: const [AutofillHints.newPassword],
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
                  final raw = (value ?? '').trim();
                  if (raw.isEmpty) {
                    return 'Enter a password.';
                  }
                  if (raw.length < 6) {
                    return 'Password must be at least 6 characters.';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _signup(),
              ),
              const SizedBox(height: 10),
              const HelpLinks(),
              FormField<bool>(
                initialValue: false,
                validator: (accepted) => accepted == true
                    ? null
                    : 'Confirm your age and agreement before signing up.',
                builder: (field) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Material(
                      type: MaterialType.transparency,
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: field.value,
                        onChanged: _loading ? null : field.didChange,
                        title: const Text(
                          signupAcknowledgment,
                          style: TextStyle(fontSize: 14, height: 1.4),
                        ),
                      ),
                    ),
                    if (field.hasError)
                      Text(field.errorText!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AuthPrimaryCapsuleButton(
                label: 'Create account',
                loading: _loading,
                onPressed: _signup,
              ),
              const SizedBox(height: 10),
              AuthBottomCrossLink(
                promptText: 'Already have an account?',
                actionText: 'Log in',
                onTap: _loading
                    ? null
                    : () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/login');
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
