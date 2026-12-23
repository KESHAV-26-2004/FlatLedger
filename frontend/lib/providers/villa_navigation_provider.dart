import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/local_cache_service.dart';
import 'active_villa_provider.dart';

final villaNavigationProvider =
NotifierProvider<VillaNavigationNotifier, int>(
  VillaNavigationNotifier.new,
);

class VillaNavigationNotifier extends Notifier<int> {
  final LocalCacheService _localCache = LocalCacheService();

  @override
  int build() {
    return 0;
  }

  void setIndex(int index) {
    state = index;
    if (kIsWeb) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final villaId = ref.read(activeVillaProvider)?.villa.id;
      if (uid != null && villaId != null) {
        unawaited(
          _localCache.saveWebSession(uid, villaId: villaId, tabIndex: index),
        );
      }
    }
  }
}