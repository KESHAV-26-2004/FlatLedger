import 'package:flatledger/features/villas/widgets/villa_route_scope.dart';
import 'package:flatledger/models/role.dart';
import 'package:flatledger/models/user_villa_model.dart';
import 'package:flatledger/models/villa_model.dart';
import 'package:flatledger/providers/active_villa_provider.dart';
import 'package:flatledger/providers/villa_navigation_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  for (final mode in [
    'arrow',
    'system',
    'direct link',
    'cancel swipe',
    'new selection',
  ]) {
    testWidgets('villa exit via $mode', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final active = container.read(activeVillaProvider.notifier);
      final villa = UserVillaModel(
        villa: VillaModel.fromMap({}, 'v1'),
        role: VillaRole.member,
      );
      active.selectVilla(villa);
      container.read(villaNavigationProvider.notifier).setIndex(2);
      final direct = mode == 'direct link';
      final router = GoRouter(
        initialLocation: direct ? '/villa' : '/dashboard',
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (_, _) => const Scaffold(body: Text('Dashboard')),
          ),
          GoRoute(
            path: '/villa',
            builder:
                (_, _) => VillaRouteScope(
                  villaId: 'v1',
                  child: VillaExitScope(
                    child: Consumer(
                      builder: (context, ref, _) {
                        return Scaffold(
                          body: Center(
                            child: TextButton(
                              onPressed:
                                  () => VillaExitScope.back(context, ref),
                              child: const Text('Leave villa'),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: ThemeData(platform: TargetPlatform.iOS),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (!direct) {
        router.push<void>('/villa');
        await tester.pumpAndSettle();
      }
      if (mode == 'cancel swipe') {
        final gesture = await tester.startGesture(const Offset(1, 250));
        await gesture.moveBy(const Offset(80, 0));
        await gesture.moveBy(const Offset(80, 0));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          router
              .routerDelegate
              .navigatorKey
              .currentState!
              .userGestureInProgress,
          isTrue,
        );
        await gesture.up();
        await tester.pumpAndSettle();
        expect(active.isLeaving, isFalse);
        expect(container.read(activeVillaProvider), villa);
        expect(container.read(villaNavigationProvider), 2);
        expect(find.text('Leave villa'), findsOneWidget);
        return;
      }
      if (mode == 'system') {
        await tester.binding.handlePopRoute();
      } else {
        await tester.tap(find.text('Leave villa'));
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Leave villa'), findsOneWidget);
      expect(container.read(activeVillaProvider), villa);
      expect(container.read(villaNavigationProvider), 2);
      if (mode == 'new selection') active.selectVilla(villa);
      await tester.pumpAndSettle();
      expect(find.text('Dashboard'), findsOneWidget);
      expect(
        container.read(activeVillaProvider),
        mode == 'new selection' ? villa : null,
      );
      expect(
        container.read(villaNavigationProvider),
        mode == 'new selection' ? 2 : 0,
      );
    });
  }
}
