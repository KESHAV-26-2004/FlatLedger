import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flatledger/features/villas/expense/expense_motion.dart';
import 'package:flatledger/features/villas/expense/expense_orb.dart';
import 'package:flatledger/services/local_cache_service.dart';
import 'package:flatledger/services/api_client.dart';

void main() {
  Future<void> show(
    WidgetTester tester, {
    bool revoke = false,
    bool old = false,
    required Future<void> Function() submit,
    required Future<bool> Function() check,
    bool dark = false,
    bool resume = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.reset);
    final screen = ExpenseMotion(
      title: 'Coffee',
      amount: 200,
      count: 2,
      each: 100,
      split: 'Equal split',
      villa: 'Flat',
      revoke: revoke,
      resume: old || resume,
      started: DateTime.now().subtract(Duration(hours: old ? 25 : 0)),
      submit: submit,
      check: check,
      onConfirmed: (_) {},
      onClose: () {},
      openHistory: () {},
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? ThemeData.dark() : ThemeData.light(),
        home:
            revoke
                ? Scaffold(
                  body: Align(alignment: Alignment.bottomCenter, child: screen),
                )
                : screen,
      ),
    );
    await tester.pump();
  }

  testWidgets('red while revoking, green only after confirmation', (
    tester,
  ) async {
    final pending = Completer<void>();
    var calls = 0;
    await show(
      tester,
      revoke: true,
      dark: true,
      submit: () {
        calls++;
        return pending.future;
      },
      check: () async => false,
    );
    expect(calls, 0);
    ExpenseOrb orb() => tester.widget<ExpenseOrb>(find.byType(ExpenseOrb));
    final red = orb().tone;
    await tester.tap(find.text('Revoke expense'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(orb().tone, red);
    expect(orb().busy, true);
    expect(calls, 1);
    pending.complete();
    await tester.pumpAndSettle();
    expect(orb().tone, const Color(0xff4fd1c5));
    expect(find.text('Expense revoked'), findsOneWidget);
  });
  testWidgets('lost response checks the ledger before retrying', (
    tester,
  ) async {
    int checks = 0, calls = 0;
    await show(
      tester,
      submit: () async {
        calls++;
        throw TimeoutException('offline');
      },
      check: () async => ++checks == 2,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Expense added'), findsOneWidget);
    expect(calls, 1);
    expect(checks, 2);
  });
  testWidgets('fresh retry only after negative lookup', (tester) async {
    int calls = 0;
    await show(
      tester,
      submit: () async {
        calls++;
      },
      check: () async => false,
      resume: true,
    );
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('Expense added'), findsOneWidget);
  });
  testWidgets('expired unconfirmed submission cannot be retried', (
    tester,
  ) async {
    var calls = 0;
    await show(
      tester,
      old: true,
      submit: () async {
        calls++;
      },
      check: () async => false,
    );
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.text('Try again'), findsNothing);
    expect(find.text('Check history'), findsOneWidget);
  });
  testWidgets('denied revoke stays unconfirmed', (tester) async {
    await show(
      tester,
      revoke: true,
      submit: () async {
        throw const ApiException(statusCode: 403, message: 'Denied');
      },
      check: () async => true,
    );
    await tester.tap(find.text('Revoke expense'));
    await tester.pumpAndSettle();
    expect(find.text('Access changed'), findsOneWidget);
    expect(find.text('Expense revoked'), findsNothing);
  });
  test(
    'pending revocations are scoped and stale replies cannot clear newer keys',
    () async {
      SharedPreferences.setMockInitialValues({});
      final cache = LocalCacheService();
      await cache.saveRevocation('a', 'v', 'e', 'key', 123);
      expect(await cache.pendingRevocation('b', 'v', 'e'), isNull);
      expect(await cache.pendingRevocation('a', 'v2', 'e'), isNull);
      await cache.clearRevocation('a', 'v', 'e', 'old');
      expect((await cache.pendingRevocation('a', 'v', 'e'))?.createdAtMs, 123);
      await cache.clearRevocation('a', 'v', 'e', 'key');
      expect(await cache.pendingRevocation('a', 'v', 'e'), isNull);
    },
  );

  testWidgets('quick response keeps Done reachable on a short screen', (
    tester,
  ) async {
    await show(tester, submit: () async {}, check: () async => false);
    tester.view.physicalSize = const Size(320, 480);
    await tester.pumpAndSettle();
    expect(find.text('Expense added'), findsOneWidget);
    await tester.ensureVisible(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Done').hitTestable(), findsOneWidget);
  });
  testWidgets('already revoked is distinguished from new success', (
    tester,
  ) async {
    await show(
      tester,
      revoke: true,
      submit: () async {
        throw const ApiException(
          statusCode: 409,
          message: 'Already revoked',
          code: 'ALREADY_VOIDED',
        );
      },
      check: () async => false,
    );
    await tester.tap(find.text('Revoke expense'));
    await tester.pumpAndSettle();
    expect(find.text('Already revoked'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });
  testWidgets('rate limits delay retry without resubmitting', (tester) async {
    int calls = 0;
    await show(
      tester,
      submit: () async {
        calls++;
        throw ApiException(
          statusCode: 429,
          message: 'Wait',
          retryAt: DateTime.now().add(const Duration(seconds: 30)),
        );
      },
      check: () async => false,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Please wait'), findsOneWidget);
    expect(find.textContaining('Try again in'), findsOneWidget);
    expect(calls, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
