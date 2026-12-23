import 'package:flutter/widgets.dart';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_client.dart';
import 'auth_provider.dart';
import 'current_user_provider.dart';
import 'refresh_provider.dart';
import 'user_join_requests_provider.dart';
import 'user_villas_provider.dart';

final waitNotificationsProvider = Provider<StreamController<RateLimitNotice?>>((
  ref,
) {
  final notices = StreamController<RateLimitNotice?>.broadcast();
  ref.onDispose(notices.close);
  return notices;
});

final Provider<ApiClient> apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    onWait: ref.watch(waitNotificationsProvider).add,
    onReconnect: (uid) {
      if (ref.read(currentUserProvider).hasError) {
        ref.invalidate(currentUserProvider);
      }
      if (ref.read(userVillasProvider).hasError) {
        ref.invalidate(userVillasProvider);
      }
      if (ref.read(userJoinRequestsProvider).hasError) {
        ref.invalidate(userJoinRequestsProvider);
      }
      unawaited(ref.read(appRefreshProvider).reconcilePendingOperations(uid));
    },
    onSessionRevoked:
        (uid) => ref.read(authControllerProvider).sessionRevoked(uid),
    onAccountDisabled:
        (uid) =>
            ref.read(authControllerProvider).handleAccountDisabled(uid: uid),
  );
  final lifecycle = AppLifecycleListener(
    onStateChange:
        (state) => client.setBackground(state != AppLifecycleState.resumed),
  );
  ref.onDispose(lifecycle.dispose);
  ref.onDispose(client.dispose);
  return client;
});
