import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flatledger/core/constants/app_routes.dart';
import 'package:flatledger/features/auth/login/login_screen.dart';
import '../features/villas/payment/payment_screen.dart';
import '../models/payment_args.dart';
import 'package:flatledger/features/shell/app_shell.dart';
import 'package:flatledger/features/profile/personal_dashboard_screen.dart';
import 'package:flatledger/providers/auth_provider.dart';
import 'package:flatledger/features/auth/signup/signup_screen.dart';
import 'package:flatledger/features/auth/verify_email/verify_email_screen.dart';
import 'package:flatledger/features/villas/create_villa/create_villa_screen.dart';
import 'package:flatledger/features/villas/shell/villa_shell.dart';
import 'package:flatledger/features/villas/invitation/invite_member_screen.dart';
import 'package:flatledger/features/villas/join_villa/join_villa_screen.dart';
import 'package:flatledger/features/villas/expense/add_expense_screen.dart';
import '../models/person_detail_args.dart';
import '../features/villas/person_detail/person_detail_screen.dart';
import '../features/villas/expenses_history/screen/expense_detail_screen.dart';
import '../models/expense_model.dart';
import '../features/villas/expenses_history/expense_history_screen.dart';
import '../features/personal_settings/personal_settings_screen.dart';

/// GoRouter configuration for app navigation and route guards.
final goRouterProvider = Provider<GoRouter>((ref) {

  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {

      final user = authState.value;

      final isLogin =
          state.matchedLocation == AppRoutes.login;

      final isSignup =
          state.matchedLocation == AppRoutes.signup;

      final isSplash =
          state.matchedLocation == AppRoutes.splash;

      final isVerified =
          user?.emailVerified ?? false;

      if (authState.isLoading) {
        return null;
      }

      final isVerifyEmail =
          state.matchedLocation == AppRoutes.verifyEmail;


      if(user != null && !isVerified){

        if(!isVerifyEmail){
          return AppRoutes.verifyEmail;
        }

      }

      if (user == null) {

        if (!isLogin && !isSignup) {
          return AppRoutes.login;
        }

        return null;
      }

      if ((isLogin || isSignup || isSplash)) {
        return AppRoutes.dashboard;
      }

      return null;

    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (context,state)=>
        const SignupScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (context,state)=>
        const VerifyEmailScreen(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (context, state) =>
        const PersonalDashboardScreen(),
      ),
      GoRoute(
        path: '/create-villa',
        builder: (context,state)
        => const CreateVillaScreen(),
      ),
      GoRoute(
        path:'/join-villa',
        builder:(context,state)=>
        const JoinVillaScreen(),
      ),
      GoRoute(
        path: '/personal-settings',
        builder: (context, state) {

          final highlight =
          state.extra is PersonalSettingHighlight
              ? state.extra as PersonalSettingHighlight
              : PersonalSettingHighlight.none;

          return PersonalSettingsScreen(
            highlight: highlight,
          );
        },
      ),
      GoRoute(
        path:'/villa-home',
        builder:(context,state)
        => const VillaShell(),
      ),
      GoRoute(
        path:'/invite-member',
        builder:(context,state)=>
        const InviteMemberScreen(),
      ),
      GoRoute(
        path:'/add-expense',
        builder:(context,state)=>
        const AddExpenseScreen(),
      ),
      GoRoute(
        path: '/person-detail',
        builder: (context, state){

          final args =
          state.extra as PersonDetailArgs;


          return PersonDetailScreen(
            args: args,
          );

        },
      ),
      GoRoute(
        path:'/payment',
        builder:(context,state){

          final args =
          state.extra as PaymentArgs;


          return PaymentScreen(
            args:args,
          );

        },
      ),
      GoRoute(
        path:'/expense-history',
        builder:(context,state){

          final villaId =
          state.extra as String;


          return ExpenseHistoryScreen(
            villaId:villaId,
          );

        },
      ),
      GoRoute(
        path:'/expense-detail',
        builder:(context,state){

          final expense =
          state.extra as ExpenseModel;


          return ExpenseDetailScreen(
            expense: expense,
          );

        },
      ),
    ],
  );
});

/// Temporary splash screen shown on app launch.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('FlatLedger'),
      ),
    );
  }
}
