import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/activity_model.dart';
import '../repositories/activity_repository.dart';
import '../services/activity_service.dart';

// =============================================================
// REPOSITORY
// =============================================================

final activityRepositoryProvider =
Provider<ActivityRepository>((ref) {
  return ActivityRepository(
    service: ActivityService(),
  );
});

// =============================================================
// HOME STATE
// =============================================================

class HomeActivityState {
  final String? villaId;
  final List<ActivityModel> activities;
  final bool loading;

  const HomeActivityState({
    this.villaId,
    this.activities = const [],
    this.loading = false,
  });

  HomeActivityState copyWith({
    String? villaId,
    List<ActivityModel>? activities,
    bool? loading,
  }) {
    return HomeActivityState(
      villaId: villaId ?? this.villaId,
      activities: activities ?? this.activities,
      loading: loading ?? this.loading,
    );
  }
}

// =============================================================
// HOME NOTIFIER
// =============================================================

class HomeActivityNotifier
    extends Notifier<HomeActivityState> {
  late ActivityRepository repository;

  StreamSubscription<List<ActivityModel>>?
  _activitySubscription;

  @override
  HomeActivityState build() {
    repository = ref.read(
      activityRepositoryProvider,
    );

    ref.onDispose(() {
      _activitySubscription?.cancel();
    });

    return const HomeActivityState();
  }

  void watchRealtime(String villaId) {
    if (state.villaId == villaId &&
        _activitySubscription != null) {
      return;
    }

    _activitySubscription?.cancel();

    state = HomeActivityState(
      villaId: villaId,
      loading: true,
    );

    _activitySubscription =
        repository
            .watchVillaActivities(
          villaId: villaId,
          limit: 15,
        )
            .listen(
              (activities) {
            if (state.villaId != villaId) {
              return;
            }

            state = HomeActivityState(
              villaId: villaId,
              activities: activities,
              loading: false,
            );
          },
          onError: (error) {
            state = state.copyWith(
              loading: false,
            );
          },
        );
  }

  void stopWatching() {
    _activitySubscription?.cancel();
    _activitySubscription = null;
  }
}

// =============================================================
// HISTORY STATE
// =============================================================

class ActivityHistoryState {
  final String? villaId;
  final List<ActivityModel> activities;
  final bool loading;
  final bool hasMore;
  final DocumentSnapshot? lastDocument;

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
    DocumentSnapshot? lastDocument,
  }) {
    return ActivityHistoryState(
      villaId: villaId ?? this.villaId,
      activities: activities ?? this.activities,
      loading: loading ?? this.loading,
      hasMore: hasMore ?? this.hasMore,
      lastDocument:
      lastDocument ?? this.lastDocument,
    );
  }
}

// =============================================================
// HISTORY NOTIFIER
// =============================================================

class ActivityHistoryNotifier
    extends Notifier<ActivityHistoryState> {
  late ActivityRepository repository;

  static const int pageSize = 15;

  @override
  ActivityHistoryState build() {
    repository = ref.read(
      activityRepositoryProvider,
    );

    return const ActivityHistoryState();
  }

  // ===========================================================
  // INITIAL PAGE
  // ===========================================================

  Future<void> loadInitial(
      String villaId,
      ) async {
    if (state.villaId == villaId &&
        state.activities.isNotEmpty) {
      return;
    }

    if (state.loading) {
      return;
    }

    state = ActivityHistoryState(
      villaId: villaId,
      loading: true,
    );

    try {
      final page =
      await repository.getVillaActivities(
        villaId: villaId,
        limit: pageSize,
      );

      state = ActivityHistoryState(
        villaId: villaId,
        activities: page.activities,
        lastDocument: page.lastDocument,
        hasMore:
        page.activities.length == pageSize,
        loading: false,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
      );
    }
  }

  // ===========================================================
  // LOAD NEXT 15
  // ===========================================================

  Future<void> loadMore(
      String villaId,
      ) async {
    if (state.loading ||
        !state.hasMore ||
        state.villaId != villaId) {
      return;
    }

    state = state.copyWith(
      loading: true,
    );

    try {
      final page =
      await repository.getVillaActivities(
        villaId: villaId,
        lastDocument: state.lastDocument,
        limit: pageSize,
      );

      final existingIds = state.activities
          .map((activity) => activity.id)
          .toSet();

      final newActivities =
      page.activities.where(
            (activity) =>
        !existingIds.contains(activity.id),
      );

      state = state.copyWith(
        activities: [
          ...state.activities,
          ...newActivities,
        ],
        lastDocument: page.lastDocument,
        hasMore:
        page.activities.length == pageSize,
        loading: false,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
      );
    }
  }

  // ===========================================================
  // REFRESH
  // ===========================================================

  Future<void> refresh(
      String villaId,
      ) async {
    state = ActivityHistoryState(
      villaId: villaId,
      loading: true,
    );

    try {
      final page =
      await repository.getVillaActivities(
        villaId: villaId,
        limit: pageSize,
      );

      state = ActivityHistoryState(
        villaId: villaId,
        activities: page.activities,
        lastDocument: page.lastDocument,
        hasMore:
        page.activities.length == pageSize,
        loading: false,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
      );
    }
  }
}

// =============================================================
// PROVIDERS
// =============================================================

final homeActivityProvider =
NotifierProvider<
    HomeActivityNotifier,
    HomeActivityState>(
  HomeActivityNotifier.new,
);

final activityHistoryProvider =
NotifierProvider<
    ActivityHistoryNotifier,
    ActivityHistoryState>(
  ActivityHistoryNotifier.new,
);