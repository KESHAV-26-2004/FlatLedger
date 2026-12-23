import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_villa_model.dart';
import '../services/local_cache_service.dart';
import 'villa_navigation_provider.dart';

final activeVillaProvider =
NotifierProvider<ActiveVillaNotifier, UserVillaModel?>(
  ActiveVillaNotifier.new,
);

class ActiveVillaNotifier extends Notifier<UserVillaModel?> {
  final LocalCacheService _localCache = LocalCacheService();
  Object? _exit;
  bool get isLeaving => _exit != null;

  @override
  UserVillaModel? build() {
    return null;
  }

  void selectVilla(UserVillaModel villa) {
    _exit = null;
    state = villa;
    if (kIsWeb) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        final tabIndex = ref.read(villaNavigationProvider);
        unawaited(
          _localCache.saveWebSession(
            uid,
            villaId: villa.villa.id,
            tabIndex: tabIndex,
          ),
        );
      }
    }
  }

  // Forget the saved destination immediately, but keep rendering the outgoing
  // villa until the navigator has removed it. A new selection cancels cleanup.
  Future<void> leaveAfter(Future<void> transition) async {
    if (isLeaving || state == null) return;
    final exit = _exit = Object();
    _forgetWebSession();
    await transition;
    if (!ref.mounted || _exit != exit) return;
    _exit = null;
    state = null;
    ref.read(villaNavigationProvider.notifier).setIndex(0);
  }

  void clearVilla() {
    _exit = null;
    state = null;
    _forgetWebSession();
  }

  void _forgetWebSession() {
    if (kIsWeb) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        unawaited(_localCache.clearWebSession(uid));
      }
    }
  }
}
