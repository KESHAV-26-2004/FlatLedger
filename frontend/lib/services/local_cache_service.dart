import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persists non-sensitive warm-start JSON caches (ETag + response payload)
/// strictly scoped to the active Firebase UID, failing silently when storage
/// is unavailable (e.g. unit tests or restricted web contexts).
class LocalCacheService {
  static const String _prefix = 'fl_cache_v1_';
  static const String _webSessionPrefix = 'fl_web_session_v1_';
  static const String _pendingPaymentPrefix = 'fl_pending_pay_v1_';
  static const String _pendingPaymentsPrefix = 'fl_pending_pays_v1_';
  static const String _pendingExpensesPrefix = 'fl_pending_exps_v1_';
  static const String _revokePrefix = 'fl_revoke_v1:';

  String _storageKey(String uid, String cacheKey) {
    final safeKey = cacheKey.replaceAll(RegExp(r'[^a-zA-Z0-9_:/-]'), '_');
    return '$_prefix${uid}_$safeKey';
  }

  Future<Map<String, dynamic>?> readJson(String uid, String cacheKey) async {
    if (uid.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey(uid, cacheKey));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> writeJson(
    String uid,
    String cacheKey,
    Map<String, dynamic> payload,
  ) async {
    if (uid.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey(uid, cacheKey), jsonEncode(payload));
    } catch (_) {
      // Ignore storage failures so network flow is never interrupted.
    }
  }

  Future<void> remove(String uid, String cacheKey) async {
    if (uid.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey(uid, cacheKey));
    } catch (_) {}
  }

  Future<void> clearUser(String uid, {bool preservePending = false}) async {
    if (uid.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final userPrefix = '$_prefix${uid}_';
      final keys = prefs.getKeys().where((k) => k.startsWith(userPrefix)).toList();
      for (final k in keys) {
        await prefs.remove(k);
      }
      await prefs.remove('$_webSessionPrefix$uid');
      if (preservePending) return;
      for (final key in prefs.getKeys().where((k) => k.startsWith('$_revokePrefix$uid:')).toList()) {
        await prefs.remove(key);
      }
      await prefs.remove('$_pendingPaymentPrefix$uid');
      await prefs.remove('$_pendingPaymentsPrefix$uid');
      await prefs.remove('$_pendingExpensesPrefix$uid');
    } catch (_) {}
  }

  Map<String, dynamic> _readMap(
    SharedPreferences prefs,
    String storageKey,
  ) {
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? Map<String, dynamic>.from(decoded)
          : {};
    } catch (_) {
      return {};
    }
  }

  ({String key, String villaId, String toUserId, int amountPaise})?
      _parsePendingPayment(Object? raw) {
    if (raw is! Map) return null;
    final key = raw['key'] as String? ?? '';
    final villaId = raw['villaId'] as String? ?? '';
    final toUserId = raw['toUserId'] as String? ?? '';
    final amountPaise = (raw['amountPaise'] as num?)?.toInt() ?? 0;
    if (key.isEmpty || villaId.isEmpty || toUserId.isEmpty || amountPaise <= 0) {
      return null;
    }
    return (
      key: key,
      villaId: villaId,
      toUserId: toUserId,
      amountPaise: amountPaise,
    );
  }

  Future<void> savePendingPayment(
    String uid, {
    required String key,
    required String villaId,
    required String toUserId,
    required int amountPaise,
  }) async {
    if (uid.isEmpty || key.isEmpty || villaId.isEmpty || toUserId.isEmpty) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final map = _readMap(prefs, '$_pendingPaymentsPrefix$uid');
    map[key] = {
      'key': key,
      'villaId': villaId,
      'toUserId': toUserId,
      'amountPaise': amountPaise,
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
    };
    final saved = await prefs.setString('$_pendingPaymentsPrefix$uid', jsonEncode(map));
    if (!saved) throw StateError('Could not persist the pending operation');
  }

  Future<({String key, String villaId, String toUserId, int amountPaise})?>
      readPendingPayment(
    String uid, {
    String? villaId,
    String? toUserId,
  }) async {
    if (uid.isEmpty) return null;
    final payments = await listPendingPayments(uid);
    for (final payment in payments.reversed) {
      if ((villaId == null || payment.villaId == villaId) &&
          (toUserId == null || payment.toUserId == toUserId)) {
        return payment;
      }
    }
    return null;
  }

  Future<List<({String key, String villaId, String toUserId, int amountPaise})>>
      listPendingPayments(String uid) async {
    if (uid.isEmpty) return const [];
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _readMap(prefs, '$_pendingPaymentsPrefix$uid');
      final items =
          <({String key, String villaId, String toUserId, int amountPaise})>[];
      for (final value in map.values) {
        final parsed = _parsePendingPayment(value);
        if (parsed != null) items.add(parsed);
      }
      final legacyRaw = prefs.getString('$_pendingPaymentPrefix$uid');
      if (legacyRaw != null && legacyRaw.isNotEmpty) {
        final legacy = _parsePendingPayment(jsonDecode(legacyRaw));
        if (legacy != null &&
            !items.any((e) => e.key == legacy.key)) {
          items.insert(0, legacy);
        }
      }
      return items;
    } catch (_) {
      return const [];
    }
  }

  Future<void> clearPendingPayment(String uid, {required String key}) async {
    if (uid.isEmpty || key.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacy = _readMap(prefs, '$_pendingPaymentPrefix$uid');
      if (legacy['key'] == key) await prefs.remove('$_pendingPaymentPrefix$uid');
      final storageKey = '$_pendingPaymentsPrefix$uid';
      final map = _readMap(prefs, storageKey);
      // Older versions indexed these entries by villa and recipient.
      map.removeWhere((_, value) => value is Map && value['key'] == key);
      if (map.isEmpty) {
        await prefs.remove(storageKey);
      } else {
        await prefs.setString(storageKey, jsonEncode(map));
      }
    } catch (_) {}
  }

  Future<({String key, int createdAtMs})?> pendingRevocation(String uid,String villaId,String expenseId) async {
    final prefs = await SharedPreferences.getInstance();
    final data = _readMap(prefs,'$_revokePrefix$uid:$villaId:$expenseId');
    final key = data['key'];
    if(key is! String || key.isEmpty) return null;
    return (key:key,createdAtMs:(data['createdAtMs'] as num?)?.toInt() ?? 0);
  }

  Future<void> saveRevocation(String uid,String villaId,String expenseId,String key,int createdAtMs) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString('$_revokePrefix$uid:$villaId:$expenseId',
        jsonEncode({'key':key,'createdAtMs':createdAtMs}));
    if(!saved) throw StateError('Could not save the revocation reference');
  }

  Future<void> clearRevocation(String uid,String villaId,String expenseId,String key) async {
    final prefs = await SharedPreferences.getInstance();
    final name = '$_revokePrefix$uid:$villaId:$expenseId';
    if(_readMap(prefs,name)['key']==key) await prefs.remove(name);
  }

  Future<int> paymentAttemptTime(String uid, String key) async {
    final prefs = await SharedPreferences.getInstance();
    final entry = _readMap(prefs, '$_pendingPaymentsPrefix$uid')[key];
    return entry is Map ? (entry['createdAtMs'] as num?)?.toInt() ?? 0 : 0;
  }

  Future<int> expenseAttemptTime(String uid,String key) async {
    final prefs = await SharedPreferences.getInstance();
    final entry = _readMap(prefs,'$_pendingExpensesPrefix$uid')[key];
    return entry is Map ? (entry['createdAtMs'] as num?)?.toInt() ?? 0 : 0;
  }

  Future<String?> findPendingExpenseKey(String uid, String details) async {
    final prefs = await SharedPreferences.getInstance();
    final map = _readMap(prefs, '$_pendingExpensesPrefix$uid');
    for (final entry in map.entries) {
      if (entry.value is Map && entry.value['details'] == details) {
        return entry.key;
      }
    }
    return null;
  }

  Future<void> savePendingExpense(
    String uid, {
    required String key,
    required String villaId,
    required String title,
    String? details,
    required int amountPaise,
  }) async {
    if (uid.isEmpty || key.isEmpty || villaId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final map = _readMap(prefs, '$_pendingExpensesPrefix$uid');
    map[key] = {
      'key': key,
      'villaId': villaId,
      'title': title,
      if (details != null) 'details': details,
      'amountPaise': amountPaise,
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
    };
    final saved = await prefs.setString('$_pendingExpensesPrefix$uid', jsonEncode(map));
    if (!saved) throw StateError('Could not persist the pending operation');
  }

  Future<List<({String key, String villaId, String title, int amountPaise})>>
      listPendingExpenses(String uid) async {
    if (uid.isEmpty) return const [];
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _readMap(prefs, '$_pendingExpensesPrefix$uid');
      final items =
          <({String key, String villaId, String title, int amountPaise})>[];
      for (final value in map.values) {
        if (value is! Map) continue;
        final key = value['key'] as String? ?? '';
        final villaId = value['villaId'] as String? ?? '';
        final title = value['title'] as String? ?? '';
        final amountPaise = (value['amountPaise'] as num?)?.toInt() ?? 0;
        if (key.isEmpty || villaId.isEmpty || amountPaise <= 0) continue;
        items.add((
          key: key,
          villaId: villaId,
          title: title,
          amountPaise: amountPaise,
        ));
      }
      return items;
    } catch (_) {
      return const [];
    }
  }

  Future<void> clearPendingExpense(String uid, {String? key}) async {
    if (uid.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (key == null || key.isEmpty) {
        await prefs.remove('$_pendingExpensesPrefix$uid');
        return;
      }
      final map = _readMap(prefs, '$_pendingExpensesPrefix$uid');
      map.remove(key);
      if (map.isEmpty) {
        await prefs.remove('$_pendingExpensesPrefix$uid');
      } else {
        await prefs.setString('$_pendingExpensesPrefix$uid', jsonEncode(map));
      }
    } catch (_) {}
  }

  Future<void> saveWebSession(
    String uid, {
    required String villaId,
    required int tabIndex,
  }) async {
    if (uid.isEmpty || villaId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '$_webSessionPrefix$uid',
        jsonEncode({'villaId': villaId, 'tabIndex': tabIndex}),
      );
    } catch (_) {}
  }

  Future<({String villaId, int tabIndex})?> readWebSession(String uid) async {
    if (uid.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_webSessionPrefix$uid');
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final villaId = decoded['villaId'] as String?;
      if (villaId == null || villaId.isEmpty) return null;
      final tabIndex = (decoded['tabIndex'] as num?)?.toInt() ?? 0;
      return (villaId: villaId, tabIndex: tabIndex.clamp(0, 3));
    } catch (_) {
      return null;
    }
  }

  Future<void> clearWebSession(String uid) async {
    if (uid.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_webSessionPrefix$uid');
    } catch (_) {}
  }
}
