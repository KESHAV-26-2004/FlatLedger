import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flatledger/app/theme/dark_theme.dart';
import 'package:flatledger/app/theme/light_theme.dart';
import 'package:flatledger/app/router.dart';
import 'package:flatledger/providers/theme_provider.dart';

class FlatLedgerApp extends ConsumerWidget {
  const FlatLedgerApp({super.key});

  @override
  Widget build(
      BuildContext context,
      WidgetRef ref,
      ) {
    final router = ref.watch(goRouterProvider);

    final themeMode = ref.watch(themeProvider);

    return MaterialApp.router(
      title: 'FlatLedger',

      debugShowCheckedModeBanner: false,

      theme: AppLightTheme.theme,

      darkTheme: AppDarkTheme.theme,

      themeMode: themeMode,

      routerConfig: router,

      builder: (
          context,
          child,
          ) {
        return _ResponsiveAppContainer(
          child: child ?? const SizedBox(),
        );
      },
    );
  }
}


class _ResponsiveAppContainer extends StatelessWidget {
  final Widget child;

  const _ResponsiveAppContainer({
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        // -----------------------------------------------------
        // Mobile / small tablet
        // Behave exactly like the Android/iOS application.
        // -----------------------------------------------------
        if (width <= 600) {
          return SizedBox(
            width: double.infinity,
            height: double.infinity,
            child: child,
          );
        }

        // -----------------------------------------------------
        // Desktop / large screen
        // Keep the application app-like instead of stretching
        // the mobile UI across the entire monitor.
        // -----------------------------------------------------
        return ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 600,
              ),
              child: SizedBox(
                width: 600,
                height: double.infinity,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}