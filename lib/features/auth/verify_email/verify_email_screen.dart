import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../providers/auth_provider.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {

  const VerifyEmailScreen({
    super.key,
  });

  @override
  ConsumerState<VerifyEmailScreen> createState() =>
      _VerifyEmailScreenState();
}

class _VerifyEmailScreenState
    extends ConsumerState<VerifyEmailScreen> {

  bool loading = false;

  Future<void> checkVerification() async {
    if(!mounted) return;
    setState(() {
      loading = true;
    });

    try {

      final verified =
      await ref
          .read(authControllerProvider)
          .checkVerification();

      if(!mounted) return;

      if(verified){
        context.go('/dashboard');
      }
      else{
        ScaffoldMessenger.of(context)
            .showSnackBar(
          const SnackBar(
            content: Text(
              "Email is not verified yet",
            ),
          ),
        );
      }

    }
    catch(e){

      if(!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            e.toString(),
          ),
        ),
      );

    }
    finally{

      if(mounted){
        setState(() {
          loading=false;
        });
      }

    }
  }

  Future<void> resendEmail() async {
    await ref
        .read(authControllerProvider)
        .resendVerification();

    if(!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(

      const SnackBar(

        content:
        Text(
            "Verification email sent"
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email =
        ref.watch(authControllerProvider).currentEmail ?? "";

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [

                  const Icon(
                    Icons.mark_email_read_outlined,
                    size: 70,
                    color: Colors.tealAccent,
                  ),

                  const SizedBox(height: 24),

                  const Text(
                    "Verify your email",
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    "We have sent a verification link to",
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 8),

                  Text(
                    email,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 35),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                      loading ? null : checkVerification,

                      child: loading
                          ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(),
                      )
                          : const Text(
                        "I have verified my email",
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  TextButton(
                    onPressed: resendEmail,
                    child: const Text(
                      "Resend verification email",
                    ),
                  ),

                  const SizedBox(height: 8),

                  TextButton(
                    onPressed: () async {

                      await ref
                          .read(authControllerProvider)
                          .logout();

                      if(!mounted) return;

                      context.go('/login');
                    },
                    child: const Text(
                      "Use another account",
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