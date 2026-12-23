import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/activity_model.dart';
import '../repositories/activity_repository.dart';
import '../services/activity_service.dart';
import 'api_provider.dart';
import 'auth_provider.dart';

final activityServiceProvider = Provider<ActivityService>((ref) {
  return ActivityService(
    apiClient: ref.read(apiClientProvider),
    userService: ref.read(userServiceProvider),
  );
});

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  return ActivityRepository(
    service: ref.read(activityServiceProvider),
  );
});

class HomeActivityState {
  final String? villaId;
  final List<ActivityModel> activities;
  final bool loading;
  final bool fromCache;
  final bool refreshFailed;
  final bool isOfflineError;
  final DateTime? fetchedAt;

  const HomeActivityState({
    this.villaId,
    this.activities = const [],
    this.loading = false,
    this.fromCache = false,
    this.refreshFailed = false,
    this.isOfflineError = false,
    this.fetchedAt,
  });

  HomeActivityState copyWith({
    String? villaId,
    List<ActivityModel>? activities,
    bool? loading,
    bool? fromCache,
    bool? refreshFailed,
    bool? isOfflineError,
    DateTime? fetchedAt,
  }) {
    return HomeActivityState(
      villaId: villaId ?? this.villaId,
      activities: activities ?? this.activities,
      loading: loading ?? this.loading,
      fromCache: fromCache ?? this.fromCache,
      refreshFailed: refreshFailed ?? this.refreshFailed,
      isOfflineError: isOfflineError ?? this.isOfflineError,
      fetchedAt: fetchedAt ?? this.fetchedAt,
    );
  }
}

class HomeActivityNotifier extends Notifier<HomeActivityState> {
  late ActivityRepository repository;
  late ActivityService _activityService;
  StreamSubscription<List<ActivityModel>>? _activitySubscription;
  StreamSubscription<MapEntry<String, VillaHomePayload>>? _homeSubscription;

  @override
  HomeActivityState build() {
    ref.watch(sessionUidProvider);
    repository = ref.read(activityRepositoryProvider);
    _activityService = ref.read(activityServiceProvider);
    ref.onDispose(() {
      _activitySubscription?.cancel();
      _homeSubscription?.cancel();
      _homeSubscription = null;
      _activitySubscription = null;
    });
    return const HomeActivityState();
  }

  void watchRealtime(String villaId) {
    if (state.villaId == villaId && _homeSubscription != null) {
      return;
    }
    _bindHomeStream(villaId);
  }

  void _bindHomeStream(String villaId) {
    _homeSubscription?.cancel();
    _activitySubscription?.cancel();

    final latest = _activityService.latestHomePayload(villaId);
    state = HomeActivityState(
      villaId: villaId,
      activities: latest?.activities ??
          (state.villaId == villaId ? state.activities : const []),
      loading: latest == null,
      fromCache: latest?.fromCache ?? false,
      refreshFailed: latest?.refreshFailed ?? false,
      isOfflineError: latest?.isOfflineError ?? false,
      fetchedAt: latest?.fetchedAt,
    );

    _homeSubscription = _activityService.homeStream.listen((entry) {
      if (entry.key != villaId || state.villaId != villaId) return;
      state = HomeActivityState(
        villaId: villaId,
        activities: entry.value.activities,
        loading: false,
        fromCache: entry.value.fromCache,
        refreshFailed: entry.value.refreshFailed,
        isOfflineError: entry.value.isOfflineError,
        fetchedAt: entry.value.fetchedAt,
      );
    });
  }

  Future<void> refresh(String villaId) async {
    _bindHomeStream(villaId);
  }

  void stopWatching() {
    _activitySubscription?.cancel();
    _activitySubscription = null;
    _homeSubscription?.cancel();
    _homeSubscription = null;
  }
}

class ActivityHistoryState {
  final String? villaId;
  final List<ActivityModel> activities;
  final bool loading;
  final bool hasMore;
  final String? lastDocument;

  const ActivityHistoryState({
    this.villaId,
    this.activities = const [],
    this.loading = false,
    this.hasMore = true,
    this.lastDocument,
  });

  ActivityHistoryState copyWith({
    String? villaId,
    List<ActivityModel>? activities,
    bool? loading,
    bool? hasMore,
    String? lastDocument,
  }) {
    return ActivityHistoryState(
      villaId: villaId ?? this.villaId,
      activities: activities ?? this.activities,
      loading: loading ?? this.loading,
      hasMore: hasMore ?? this.hasMore,
      lastDocument: lastDocument ?? this.lastDocument,
    );
  }
}

class ActivityHistoryNotifier extends Notifier<ActivityHistoryState> {
  late ActivityRepository repository;
  static const int pageSize = 15;

  @override
  ActivityHistoryState build() {
    repository = ref.read(activityRepositoryProvider);
    return const ActivityHistoryState();
  }

  Future<void> loadInitial(String villaId) async {
    if (state.villaId == villaId && state.activities.isNotEmpty) return;
    if (state.loading) return;

    state = ActivityHistoryState(villaId: villaId, loading: true);

    try {
      final page = await repository.getVillaActivities(
        villaId: villaId,
        limit: pageSize,
      );

      state = ActivityHistoryState(
        villaId: villaId,
        activities: page.activities,
        lastDocument: page.lastDocument,
        hasMore: page.activities.length == pageSize,
        loading: false,
      );
    } catch (_) {
      state = state.copyWith(loading: false);
    }
  }

  Future<void> loadMore(String villaId) async {
    if (state.loading || !state.hasMore || state.villaId != villaId) return;

    state = state.copyWith(loading: true);

    try {
      final page = await repository.getVillaActivities(
        villaId: villaId,
        lastDocument: state.lastDocument,
        limit: pageSize,
      );

      final existingIds = state.activities.map((a) => a.id).toSet();
      final newActivities = page.activities.where(
        (a) => !existingIds.contains(a.id),
      );

      state = state.copyWith(
        activities: [...state.activities, ...newActivities],
        lastDocument: page.lastDocument,
        hasMore: page.activities.length == pageSize,
        loading: false,
      );
    } catch (_) {
      state = state.copyWith(loading: false);
    }
  }

  Future<void> refreshIfLoaded(String villaId) async {
    if (state.villaId != villaId) return;
    await refresh(villaId);
  }

  Future<void> refresh(String villaId) async {
    state = state.copyWith(villaId: villaId, loading: true);

    try {
      final page = await repository.getVillaActivities(
        villaId: villaId,
        limit: pageSize,
      );

      state = ActivityHistoryState(
        villaId: villaId,
        activities: page.activities,
        lastDocument: page.lastDocument,
        hasMore: page.activities.length == pageSize,
        loading: false,
      );
    } catch (_) {
      state = state.copyWith(loading: false);
    }
  }
}

final homeActivityProvider =
    NotifierProvider<HomeActivityNotifier, HomeActivityState>(
      HomeActivityNotifier.new,
    );

final activityHistoryProvider =
    NotifierProvider<ActivityHistoryNotifier, ActivityHistoryState>(
      ActivityHistoryNotifier.new,
    );
