import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flatledger/services/api_client.dart';
import 'package:flatledger/services/local_cache_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestUser extends Fake implements User {
  _TestUser(this.uid);

  @override
  final String uid;

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    if (forceRefresh) refreshes++;
    return 'test';
  }

  int refreshes = 0;
}

class _TestAuth extends Fake implements FirebaseAuth {
  @override
  User? currentUser = _TestUser('user');
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'duplicate reads share one request, parallel 401s share one refresh and pause',
    () async {
      final auth = _TestAuth();
      var requests = 0;
      final api = ApiClient(
        auth: auth,
        baseUrl: 'https://example.invalid/api',
        client: MockClient((request) async {
          requests++;
          return http.Response('{}', 401);
        }),
      );
      final first = api.get('/villas');
      expect(identical(first, api.get('/villas')), isTrue);
      await Future.wait([
        for (final result in [first, api.get('/me')])
          expectLater(result, throwsA(isA<ApiException>())),
      ]);
      expect((auth.currentUser as _TestUser).refreshes, 1);
      expect(requests, 4);
      await expectLater(api.get('/me'), throwsA(isA<ApiException>()));
      expect(requests, 4);
      api.dispose();
    },
  );

  test(
    'a payment cooldown applies across villas and leaves reads available',
    () async {
      var requests = 0;
      final notices = <RateLimitNotice?>[];
      final api = ApiClient(
        auth: _TestAuth(),
        baseUrl: 'https://example.invalid/api',
        onWait: notices.add,
        client: MockClient((request) async {
          requests++;
          return request.method == 'GET'
              ? http.Response('{}', 200)
              : http.Response(
                '{}',
                429,
                headers: {'retry-after': '42', 'x-ratelimit-scope': 'payment'},
              );
        }),
      );
      for (final id in ['a', 'b']) {
        await expectLater(
          api.post('/villas/$id/payments'),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'status', 429),
          ),
        );
      }
      expect(notices.last?.actionLabel, 'Recording payments');
      await api.get('/villas');
      expect(requests, 2);
      api.clearCache();
      expect(notices.last, isNull);
      api.dispose();
    },
  );

  test('outage, unverified email and revocation never force-refresh', () async {
    final auth = _TestAuth();
    final revoked = <String>[];
    final responses = [
      http.Response('Unavailable', 503),
      http.Response('{"code":"EMAIL_NOT_VERIFIED"}', 403),
      http.Response('{"code":"SESSION_REVOKED"}', 401),
    ];
    final api = ApiClient(
      auth: auth,
      baseUrl: 'https://example.invalid/api',
      onSessionRevoked: (uid) async {
        revoked.add(uid);
      },
      client: MockClient((_) async => responses.removeAt(0)),
    );
    for (final status in [503, 403, 401]) {
      await expectLater(
        api.get('/me'),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'status', status),
        ),
      );
    }
    expect((auth.currentUser as _TestUser).refreshes, 0);
    expect(revoked, ['user']);
    api.dispose();
  });

  testWidgets('a connection probe triggers recovery without a screen change', (
    tester,
  ) async {
    final recovered = <String>[];
    final requests = <String>[];
    final api = ApiClient(
      baseUrl: 'https://example.invalid/api',
      auth: _TestAuth(),
      onReconnect: recovered.add,
      client: MockClient((request) async {
        requests.add(request.url.path);
        if (requests.length == 1) throw http.ClientException('offline');
        return http.Response('{}', 200);
      }),
    );
    await expectLater(api.get('/villas'), throwsA(isA<ApiException>()));
    expect(api.isInOutageCooldown, isTrue);
    await tester.pump(ApiClient.outageCooldown);
    expect(requests, ['/api/villas', '/api/me']);
    expect(recovered, ['user']);
    expect(api.isInOutageCooldown, isFalse);
    api.dispose();
  });

  testWidgets('outage probe stops on auth failure instead of rescheduling', (
    tester,
  ) async {
    final requests = <String>[];
    final api = ApiClient(
      baseUrl: 'https://example.invalid/api',
      auth: _TestAuth(),
      onReconnect: (_) {},
      client: MockClient((request) async {
        requests.add(request.url.path);
        if (requests.length == 1) throw http.ClientException('offline');
        return http.Response('{"code":"SESSION_REVOKED"}', 401);
      }),
    );
    await expectLater(api.get('/villas'), throwsA(isA<ApiException>()));
    expect(api.isInOutageCooldown, isTrue);
    await tester.pump(ApiClient.outageCooldown);
    expect(requests, ['/api/villas', '/api/me']);
    expect(api.isInOutageCooldown, isFalse);
    api.dispose();
  });

  test('late responses cannot populate another account cache', () async {
    final auth = _TestAuth();
    final sent = Completer<void>();
    final response = Completer<http.Response>();
    final api = ApiClient(
      auth: auth,
      baseUrl: 'https://example.invalid/api',
      client: MockClient((request) {
        sent.complete();
        return response.future;
      }),
    );
    final result = api.get('/villas', persist: true);
    await sent.future;
    auth.currentUser = _TestUser('other');
    response.complete(
      http.Response('{"villas":[]}', 200, headers: {'etag': 'v1'}),
    );
    await expectLater(
      result,
      throwsA(
        isA<ApiException>().having(
          (error) => error.code,
          'code',
          'SESSION_CHANGED',
        ),
      ),
    );
    expect(await api.getCached('/villas'), isNull);
    api.dispose();
  });

  test(
    'completion of an older payment preserves a newer attempt to the same person',
    () async {
      final cache = LocalCacheService();
      await Future.wait([
        for (final key in ['first', 'second'])
          cache.savePendingPayment(
            'user',
            key: key,
            villaId: 'villa',
            toUserId: 'person',
            amountPaise: 100,
          ),
      ]);
      expect(await cache.listPendingPayments('user'), hasLength(2));
      await cache.clearPendingPayment('user', key: 'first');
      expect((await cache.listPendingPayments('user')).single.key, 'second');
    },
  );

  test(
    'edited expense details cannot reuse the interrupted submission key',
    () async {
      final cache = LocalCacheService();
      await cache.savePendingExpense(
        'user',
        key: 'original',
        villaId: 'villa',
        title: 'Food',
        amountPaise: 100,
        details: 'original split',
      );
      expect(await cache.findPendingExpenseKey('user', 'new split'), isNull);
      expect(
        await cache.findPendingExpenseKey('other', 'original split'),
        isNull,
      );
      expect(
        await cache.findPendingExpenseKey('user', 'original split'),
        'original',
      );
      await cache.clearPendingExpense('user', key: 'original');
      expect(
        await cache.findPendingExpenseKey('user', 'original split'),
        isNull,
      );
    },
  );

  test(
    'LocalCacheService isolates multiple pending payments without overwriting',
    () async {
      final cache = LocalCacheService();

      await cache.savePendingPayment(
        'user1',
        key: 'k-v1-a',
        villaId: 'v1',
        toUserId: 'a',
        amountPaise: 50000,
      );
      await cache.savePendingPayment(
        'user1',
        key: 'k-v2-b',
        villaId: 'v2',
        toUserId: 'b',
        amountPaise: 25000,
      );

      final first = await cache.readPendingPayment(
        'user1',
        villaId: 'v1',
        toUserId: 'a',
      );
      final second = await cache.readPendingPayment(
        'user1',
        villaId: 'v2',
        toUserId: 'b',
      );
      final list = await cache.listPendingPayments('user1');

      expect(first?.key, 'k-v1-a');
      expect(first?.amountPaise, 50000);
      expect(second?.key, 'k-v2-b');
      expect(second?.amountPaise, 25000);
      expect(list.length, 2);

      await cache.clearPendingPayment('user1', key: 'k-v1-a');
      final afterPartialClear = await cache.listPendingPayments('user1');
      expect(afterPartialClear.length, 1);
      expect(afterPartialClear.first.key, 'k-v2-b');
    },
  );

  test(
    'LocalCacheService persists pending expenses and clears all user keys on clearUser',
    () async {
      final cache = LocalCacheService();

      await cache.savePendingPayment(
        'user1',
        key: 'k-pay',
        villaId: 'v1',
        toUserId: 'a',
        amountPaise: 10000,
      );
      await cache.savePendingExpense(
        'user1',
        key: 'k-exp',
        villaId: 'v1',
        title: 'Milk',
        amountPaise: 6000,
      );
      await cache.saveWebSession('user1', villaId: 'v1', tabIndex: 2);

      expect((await cache.listPendingExpenses('user1')).length, 1);

      await cache.clearUser('user1');

      expect(await cache.listPendingPayments('user1'), isEmpty);
      expect(await cache.listPendingExpenses('user1'), isEmpty);
      expect(await cache.readWebSession('user1'), isNull);
    },
  );
}
