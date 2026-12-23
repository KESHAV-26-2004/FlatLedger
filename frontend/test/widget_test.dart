import 'package:flutter_test/flutter_test.dart';
import 'package:flatledger/app/app.dart';
import 'package:flatledger/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('FlatLedger app loads', (WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text('FlatLedger')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [goRouterProvider.overrideWithValue(router)],
        child: const FlatLedgerApp(),
      ),
    );

    expect(find.byType(FlatLedgerApp), findsOneWidget);
  });
}
