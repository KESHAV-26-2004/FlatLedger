import 'dart:async';
import '../providers/api_provider.dart';
import '../services/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flatledger/app/theme/dark_theme.dart';
import 'package:flatledger/app/theme/light_theme.dart';
import 'package:flatledger/app/router.dart';
import 'package:flatledger/core/widgets/theme_reveal_host.dart';
import 'package:flatledger/providers/theme_provider.dart';

class FlatLedgerApp extends ConsumerWidget {
  const FlatLedgerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);

    final themeMode = ref.watch(themeProvider);

    return ThemeRevealHost(
      onApplyTheme: (mode) async {
        ref.read(themeProvider.notifier).setTheme(mode);
      },
      child: MaterialApp.router(
        title: 'FlatLedger',

        debugShowCheckedModeBanner: false,

        theme: AppLightTheme.theme,

        darkTheme: AppDarkTheme.theme,

        themeMode: themeMode,

        themeAnimationDuration: Duration.zero,

        routerConfig: router,

        builder: (context, child) {
          return _WaitNotice(
            child: _ResponsiveAppContainer(child: child ?? const SizedBox()),
          );
        },
      ),
    );
  }
}

class _ResponsiveAppContainer extends StatelessWidget {
  final Widget child;

  const _ResponsiveAppContainer({required this.child});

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
              constraints: const BoxConstraints(maxWidth: 600),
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

class _WaitNotice extends ConsumerStatefulWidget {
  const _WaitNotice({required this.child});
  final Widget child;
  @override
  ConsumerState<_WaitNotice> createState() => _WaitNoticeState();
}

class _WaitNoticeState extends ConsumerState<_WaitNotice> {
  StreamSubscription<RateLimitNotice?>? _subscription;
  Timer? _timer;
  int _seconds = 0;
  String _actionLabel = 'That action';

  @override
  void initState() {
    super.initState();
    _subscription = ref.read(waitNotificationsProvider).stream.listen((notice) {
      _timer?.cancel();
      if (notice == null) {
        if (mounted) setState(() => _seconds = 0);
        return;
      }
      void update() {
        final left =
            (notice.until.difference(DateTime.now()).inMilliseconds / 1000)
                .ceil();
        if (left <= 0) _timer?.cancel();
        if (mounted) {
          setState(() {
            _actionLabel = notice.actionLabel;
            _seconds = left;
          });
        }
      }

      _timer = Timer.periodic(const Duration(seconds: 1), (_) => update());
      update();
    });
  }

  void _dismiss() {
    _timer?.cancel();
    if (mounted) setState(() => _seconds = 0);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text =
        _actionLabel == 'That action'
            ? 'Too many requests. Try again in $_seconds s.'
            : '$_actionLabel is temporarily paused. Try again in $_seconds s.';
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_seconds > 0)
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Material(
                  color: Theme.of(context).colorScheme.inverseSurface,
                  borderRadius: BorderRadius.circular(16),
                  elevation: 3,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            text,
                            style: TextStyle(
                              color:
                                  Theme.of(context).colorScheme.onInverseSurface,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Dismiss',
                          onPressed: _dismiss,
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color:
                                Theme.of(context).colorScheme.onInverseSurface,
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
    );
  }
}
