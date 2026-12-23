import 'dart:async';

import '../models/activity_model.dart';
import '../models/activity_page.dart';
import '../models/balance_model.dart';
import '../models/user_model.dart';
import 'api_client.dart';
import 'user_service.dart';

class VillaHomePayload {
  final int ledgerVersion;
  final int peopleVersion;
  final DateTime? fetchedAt;
  final bool fromCache;
  final bool refreshFailed;
  final bool isOfflineError;
  final VillaBalanceSummary balanceSummary;
  final List<ActivityModel> activities;

  const VillaHomePayload({
    this.ledgerVersion = 0,
    this.peopleVersion = 0,
    this.fetchedAt,
    this.fromCache = false,
    this.refreshFailed = false,
    this.isOfflineError = false,
    required this.balanceSummary,
    required this.activities,
  });
}

class ActivityService {
  final ApiClient _api;
  final UserService? _userService;
  final Map<String, VillaHomePayload> _latestHomeByVilla = {};
  final StreamController<MapEntry<String, VillaHomePayload>> _homeController =
      StreamController<MapEntry<String, VillaHomePayload>>.broadcast();

  ActivityService({ApiClient? apiClient, UserService? userService})
      : _api = apiClient ?? ApiClient(),
        _userService = userService;

  Stream<MapEntry<String, VillaHomePayload>> get homeStream =>
      _homeController.stream;

  VillaHomePayload? latestHomePayload(String villaId) =>
      _latestHomeByVilla[villaId];

  VillaHomePayload _parseVillaHome(Map<String, dynamic> res) {
    final rawUsers = res['users'];
    if (rawUsers is Map<String, dynamic> && _userService != null) {
      final seeded = <UserModel>[];
      for (final entry in rawUsers.entries) {
        if (entry.value is Map<String, dynamic>) {
          seeded.add(
            UserModel.fromMap(entry.value as Map<String, dynamic>, entry.key),
          );
        }
      }
      _userService.seedProfiles(seeded);
    }

    final rawSummary = res['balanceSummary'] as Map<String, dynamic>? ?? {};

    final whoOweMeRaw = rawSummary['peopleWhoOweMe'] as List? ?? [];
    final iOweRaw = rawSummary['peopleIOwe'] as List? ?? [];

    final peopleWhoOweMe = whoOweMeRaw
        .whereType<Map<String, dynamic>>()
        .map(
          (e) => PersonBalanceModel(
            userId: e['userId'] as String? ?? '',
            owesMe: (e['owesMe'] as num? ?? 0).toDouble(),
            iOwe: (e['iOwe'] as num? ?? 0).toDouble(),
          ),
        )
        .toList();

    final peopleIOwe = iOweRaw
        .whereType<Map<String, dynamic>>()
        .map(
          (e) => PersonBalanceModel(
            userId: e['userId'] as String? ?? '',
            owesMe: (e['owesMe'] as num? ?? 0).toDouble(),
            iOwe: (e['iOwe'] as num? ?? 0).toDouble(),
          ),
        )
        .toList();

    final balanceSummary = VillaBalanceSummary(
      currentUserId: rawSummary['currentUserId'] as String? ?? '',
      peopleWhoOweMe: peopleWhoOweMe,
      peopleIOwe: peopleIOwe,
      netBalance: (rawSummary['netBalance'] as num? ?? 0).toDouble(),
    );

    final rawActivities = res['activities'] as List? ?? [];
    final activities = rawActivities
        .whereType<Map<String, dynamic>>()
        .map((raw) => ActivityModel.fromMap(raw, raw['id'] as String? ?? ''))
        .toList();

    final ledgerVersion = (res['ledgerVersion'] as num? ?? 0).toInt();
    final peopleVersion = (res['peopleVersion'] as num? ?? 0).toInt();
    final savedAtMs = (res['savedAtMs'] as num?)?.toInt();

    return VillaHomePayload(
      ledgerVersion: ledgerVersion,
      peopleVersion: peopleVersion,
      fetchedAt: savedAtMs != null
          ? DateTime.fromMillisecondsSinceEpoch(savedAtMs)
          : DateTime.now(),
      fromCache: savedAtMs != null,
      balanceSummary: balanceSummary,
      activities: activities,
    );
  }

  Future<VillaHomePayload?> getCachedVillaHome(String villaId) async {
    final mem = _latestHomeByVilla[villaId];
    if (mem != null) return mem;

    final raw = await _api.getCachedWithMeta('/villas/$villaId/home');
    if (raw == null) return null;
    final parsed = _parseVillaHome(raw);
    _latestHomeByVilla[villaId] = parsed;
    if (!_homeController.isClosed) {
      _homeController.add(MapEntry(villaId, parsed));
    }
    return parsed;
  }

  Future<VillaHomePayload> getVillaHome(String villaId) async {
    final res = await _api.get('/villas/$villaId/home', persist: true);
    final payload = _parseVillaHome(res);
    final livePayload = VillaHomePayload(
      ledgerVersion: payload.ledgerVersion,
      peopleVersion: payload.peopleVersion,
      fetchedAt: DateTime.now(),
      fromCache: false,
      balanceSummary: payload.balanceSummary,
      activities: payload.activities,
    );
    _latestHomeByVilla[villaId] = livePayload;
    if (!_homeController.isClosed) {
      _homeController.add(MapEntry(villaId, livePayload));
    }
    return livePayload;
  }

  void markHomeRefreshFailed(String villaId, {required bool isOffline}) {
    final prev = _latestHomeByVilla[villaId];
    if (prev == null) return;
    final stale = VillaHomePayload(
      ledgerVersion: prev.ledgerVersion,
      peopleVersion: prev.peopleVersion,
      fetchedAt: prev.fetchedAt,
      fromCache: true,
      refreshFailed: true,
      isOfflineError: isOffline,
      balanceSummary: prev.balanceSummary,
      activities: prev.activities,
    );
    _latestHomeByVilla[villaId] = stale;
    if (!_homeController.isClosed) {
      _homeController.add(MapEntry(villaId, stale));
    }
  }

  void clearCache() {
    _latestHomeByVilla.clear();
  }

  Future<ActivityPage> getVillaActivities({
    required String villaId,
    String? lastDocument,
    int limit = 15,
  }) async {
    final res = await _api.get(
      '/villas/$villaId/activities',
      query: {
        'limit': '$limit',
        if (lastDocument != null) 'cursor': lastDocument,
      },
    );

    final list = res['activities'];
    final activities = (list is List)
        ? list
            .whereType<Map<String, dynamic>>()
            .map((raw) => ActivityModel.fromMap(raw, raw['id'] as String? ?? ''))
            .toList()
        : <ActivityModel>[];

    return ActivityPage(
      activities: activities,
      lastDocument: res['nextCursor'] as String?,
    );
  }

  Stream<List<ActivityModel>> watchVillaActivities({
    required String villaId,
    int limit = 15,
  }) {
    return Stream.fromFuture(
      getVillaActivities(villaId: villaId, limit: limit)
          .then((page) => page.activities),
    );
  }
}
