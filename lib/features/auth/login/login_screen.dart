import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_logger.dart';
import '../../../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool loading = false;
  bool obscurePassword = true;

  Future<void> login() async {

    if(!mounted) return;

    setState(() {
      loading = true;
    });


    try {

      await ref
          .read(authControllerProvider)
          .login(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );


    } catch(e, stack){
      AppLogger.error(
        "Login failed in UI",
        e,
        stack,
      );

      if(!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            "Unable to log in. Please try again.",
          ),
        ),
      );

    }


    if(!mounted) return;

    setState(() {
      loading = false;
    });

  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,

                  children: [

            const Text(
              "FlatLedger",
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),


            const SizedBox(height:40),


            TextField(
              controller: emailController,
              decoration:
              const InputDecoration(
                labelText:"Email",
              ),
            ),


            const SizedBox(height:16),


            TextField(
              controller: passwordController,
              obscureText: obscurePassword,
              decoration: InputDecoration(
                labelText: "Password",
                suffixIcon: IconButton(

                  icon: Icon(
                    obscurePassword
                        ? Icons.visibility_off
                        : Icons.visibility,
                  ),

                  onPressed: () {
                    setState(() {
                      obscurePassword =
                      !obscurePassword;
                    });
                  },
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () async {
                  if(emailController.text.trim().isEmpty){

                    ScaffoldMessenger.of(context)
                        .showSnackBar(
                      const SnackBar(
                        content:
                        Text(
                          "Enter email first",
                        ),
                      ),
                    );
                    return;
                  }

                  try {
                    await ref
                        .read(authControllerProvider)
                        .resetPassword(
                      emailController.text.trim(),
                    );

                    if(!mounted) return;
                    ScaffoldMessenger.of(context)
                        .showSnackBar(
                      const SnackBar(
                        content:
                        Text(
                          "Password reset email sent",
                        ),
                      ),
                    );
                  } catch (e, stack) {
                    AppLogger.error(
                      "Password reset failed in UI",
                      e,
                      stack,
                    );

                    if (!mounted) {
                      return;
                    }

                    ScaffoldMessenger.of(context)
                        .showSnackBar(
                      const SnackBar(
                        content: Text(
                          "Unable to send reset email. Please try again.",
                        ),
                      ),
                    );
                  }
                },
                child:
                const Text(
                  "Forgot Password?",
                ),
              ),
            ),


            SizedBox(
              width:double.infinity,

              child: ElevatedButton(

                onPressed:
                loading ? null : login,

                child:
                loading
                    ? const CircularProgressIndicator()
                    : const Text("Login"),

              )
            ),
            TextButton(
              onPressed: (){
                context.push('/signup');
              },
              child: const Text(
                "Create new account",
              ),
            ),
                  ],
                ),
              ),
            );
          },
        ),
      ),

    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}