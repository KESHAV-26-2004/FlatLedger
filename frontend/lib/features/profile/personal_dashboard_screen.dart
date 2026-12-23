import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_status_banner.dart';
import '../../core/widgets/glassy_wave_sheet.dart';
import '../../core/widgets/liquid_glass.dart';
import '../../core/widgets/server_unavailable_view.dart';
import '../../core/widgets/shimmer_skeleton.dart';
import '../../core/widgets/theme_reveal_host.dart';
import '../../core/widgets/villa_artwork.dart';
import '../../models/join_request_model.dart';
import 'widgets/empty_villa_dashboard.dart';
import '../../models/user_villa_model.dart';
import '../../providers/app_config_provider.dart';
import '../../providers/api_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/current_user_provider.dart';
import '../../providers/join_request_action_provider.dart';
import '../../providers/refresh_provider.dart';
import '../../providers/user_join_requests_provider.dart';
import '../../providers/user_villas_provider.dart';
import '../../providers/villa_provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/active_villa_provider.dart';
import '../../providers/villa_navigation_provider.dart';
import '../../services/local_cache_service.dart';

class PersonalDashboardScreen extends ConsumerStatefulWidget {
  const PersonalDashboardScreen({super.key});

  @override
  ConsumerState<PersonalDashboardScreen> createState() =>
      _PersonalDashboardScreenState();
}

class _PersonalDashboardScreenState
    extends ConsumerState<PersonalDashboardScreen>
    with WidgetsBindingObserver {
  final LocalCacheService _localCache = LocalCacheService();
  bool _webRestoreAttempted = false;
  bool _updateCheckStarted = false;
  bool _showBackOnline = false;
  Timer? _backOnlineTimer;
  Timer? _pendingSyncTimer;
  bool _foreground = true;
  int _polls = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _updateCheckStarted) return;
      _updateCheckStarted = true;
      checkAndPromptAppUpdate(context: context, ref: ref);
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        unawaited(ref.read(appRefreshProvider).reconcilePendingOperations(uid));
      }
    });
  }

  @override
  void dispose() {
    _backOnlineTimer?.cancel();
    _pendingSyncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _syncPendingRequestPolling(bool hasPending) {
    if (!_foreground || !hasPending) {
      _polls = 0;
      _pendingSyncTimer?.cancel();
      _pendingSyncTimer = null;
      return;
    }
    if (_pendingSyncTimer != null && _pendingSyncTimer!.isActive) return;
    final seconds =
        _polls < 3
            ? 20
            : _polls < 9
            ? 30
            : 60;
    _pendingSyncTimer = Timer(Duration(seconds: seconds), () {
      if (!mounted || !_foreground) return;
      _polls++;
      _syncPendingRequestPolling(true);
      if (ref.read(apiClientProvider).isInOutageCooldown) return;
      ref.invalidate(userJoinRequestsProvider);
      ref.invalidate(userVillasProvider);
    });
  }

  void _showBackOnlineConfirmation() {
    _backOnlineTimer?.cancel();
    if (!mounted) return;
    setState(() => _showBackOnline = true);
    _backOnlineTimer = Timer(const Duration(milliseconds: 2800), () {
      if (!mounted) return;
      setState(() => _showBackOnline = false);
    });
  }

  Future<bool> _reconnectDashboard({required bool needsUserProfile}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    try {
      if (needsUserProfile) {
        await ref.read(userRepositoryProvider).getUserProfile(uid);
      }
      await ref.read(villaRepositoryProvider).getUserVillas();
      await ref.read(appRefreshProvider).reconcilePendingOperations(uid);
      if (!mounted) return false;
      _showBackOnlineConfirmation();
      ref.invalidate(currentUserProvider);
      ref.invalidate(userVillasProvider);
      ref.invalidate(userJoinRequestsProvider);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    _foreground = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _pendingSyncTimer?.cancel();
      _pendingSyncTimer = null;
      return;
    }
    if (state != AppLifecycleState.resumed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      unawaited(ref.read(appRefreshProvider).reconcilePendingOperations(uid));
    }
    final reqs = ref.read(userJoinRequestsProvider).asData?.value;
    final hasPending =
        reqs?.any((r) => r.status == JoinRequestStatus.pending) ?? false;
    _syncPendingRequestPolling(hasPending);
    if (hasPending) {
      ref.invalidate(userVillasProvider);
      ref.invalidate(userJoinRequestsProvider);
    }
  }

  Future<void> _tryRestoreWebVilla(
    String uid,
    List<UserVillaModel> userVillas,
  ) async {
    if (!kIsWeb || _webRestoreAttempted || userVillas.isEmpty) return;
    _webRestoreAttempted = true;
    if (ref.read(activeVillaProvider.notifier).isLeaving) return;

    final saved = await _localCache.readWebSession(uid);
    if (!mounted ||
        saved == null ||
        ModalRoute.of(context)?.isCurrent != true ||
        ref.read(activeVillaProvider.notifier).isLeaving ||
        FirebaseAuth.instance.currentUser?.uid != uid) {
      return;
    }

    UserVillaModel? match;
    for (final uv in userVillas) {
      if (uv.villa.id == saved.villaId) {
        match = uv;
        break;
      }
    }
    if (match == null) {
      await _localCache.clearWebSession(uid);
      return;
    }

    ref.read(villaNavigationProvider.notifier).setIndex(saved.tabIndex);
    ref.read(activeVillaProvider.notifier).selectVilla(match);
    context.push('/villas/${match.villa.id}');
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    final villas = ref.watch(userVillasProvider);

    final joinRequestsAsync = ref.watch(userJoinRequestsProvider);
    final hasPendingJoin =
        joinRequestsAsync.asData?.value.any(
          (r) => r.status == JoinRequestStatus.pending,
        ) ??
        false;
    ref.listen(userJoinRequestsProvider, (_, next) {
      if (next.isLoading) return;
      if (next.hasError && _pendingSyncTimer?.isActive == true) return;
      _syncPendingRequestPolling(
        next.value?.any((r) => r.status == JoinRequestStatus.pending) ?? false,
      );
    });
    if (hasPendingJoin && _pendingSyncTimer == null) {
      _syncPendingRequestPolling(true);
    }

    final isReadOnly =
        ref.watch(appConfigProvider).asData?.value?.readOnlyMode == true;

    final isServerUnavailable =
        (user.hasError && isServerUnavailableError(user.error!)) ||
        (user.asData?.value != null &&
            villas.hasError &&
            isServerUnavailableError(villas.error!));

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/branding/mark/flatledger_mark.png',
                width: 28,
                height: 28,
                fit: BoxFit.contain,
                errorBuilder:
                    (_, __, ___) => Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Theme.of(context).colorScheme.primary,
                      size: 24,
                    ),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              "FlatLedger",
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),

        actions: [
          if (isServerUnavailable) ...[
            const ThemeToggleButton(),
            const SizedBox(width: 4),
          ] else
            IconButton(
              icon: const Icon(Icons.settings_outlined),

              tooltip: "Settings",

              onPressed: () {
                context.push('/personal-settings');
              },
            ),
        ],
      ),

      body: Stack(
        alignment: Alignment.topLeft,
        children: [
          user.when(
            loading: () {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerSkeleton(width: 200, height: 28),
                    SizedBox(height: 28),
                    ShimmerSkeleton(width: 110, height: 18),
                    SizedBox(height: 15),
                    ShimmerListCard(),
                    SizedBox(height: 12),
                    ShimmerListCard(),
                  ],
                ),
              );
            },

            error: (error, stack) {
              if (isServerUnavailableError(error)) {
                return ServerUnavailableView(
                  onReconnect:
                      () => _reconnectDashboard(needsUserProfile: true),
                );
              }
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(error.toString(), textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () {
                          ref.invalidate(currentUserProvider);
                          ref.invalidate(userVillasProvider);
                          ref.invalidate(userJoinRequestsProvider);
                        },
                        child: const Text('Try again'),
                      ),
                      TextButton(
                        onPressed: () {
                          final uid = FirebaseAuth.instance.currentUser?.uid;
                          if (uid != null) {
                            unawaited(
                              ref
                                  .read(authControllerProvider)
                                  .sessionRevoked(uid),
                            );
                          }
                        },
                        child: const Text('Sign in again'),
                      ),
                    ],
                  ),
                ),
              );
            },

            data: (profile) {
              if (profile == null) {
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text("Profile not found"),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () {
                            ref.invalidate(currentUserProvider);
                            ref.invalidate(userVillasProvider);
                          },
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text("Retry"),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (villas.hasError && isServerUnavailableError(villas.error!)) {
                return ServerUnavailableView(
                  onReconnect:
                      () => _reconnectDashboard(needsUserProfile: false),
                );
              }

              final loadedVillas = villas.asData?.value;
              final joinedIds =
                  loadedVillas?.map((v) => v.villa.id).toSet() ??
                  const <String>{};
              final pendingRequests = joinRequestsAsync.maybeWhen(
                data:
                    (reqs) =>
                        reqs
                            .where(
                              (r) =>
                                  r.status == JoinRequestStatus.pending &&
                                  !joinedIds.contains(r.villaId),
                            )
                            .toList(),
                orElse: () => <JoinRequestModel>[],
              );

              if (loadedVillas != null &&
                  loadedVillas.isEmpty &&
                  pendingRequests.isEmpty) {
                return EmptyVillaDashboard(
                  displayName: profile.name,
                  isReadOnly: isReadOnly,
                  onRefresh: () async {
                    ref.invalidate(currentUserProvider);
                    ref.invalidate(userVillasProvider);
                    ref.invalidate(userJoinRequestsProvider);
                    await ref.read(userVillasProvider.future);
                  },
                  onCreateVilla: () => context.push('/create-villa'),
                  onJoinVilla: () => context.push('/join-villa'),
                );
              }

              return Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    const MaintenanceBanner(),

                    Text(
                      profile.name.trim().isNotEmpty
                          ? "Welcome, ${profile.name}"
                          : "Welcome",
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 14),

                    const Text(
                      "Your Villas",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    const SizedBox(height: 15),

                    Expanded(
                      child: villas.when(
                        loading: () {
                          return ListView.separated(
                            itemCount: 3,
                            separatorBuilder:
                                (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, __) => const ShimmerListCard(),
                          );
                        },

                        error: (e, _) {
                          if (isServerUnavailableError(e)) {
                            return ServerUnavailableView(
                              onReconnect:
                                  () => _reconnectDashboard(
                                    needsUserProfile: false,
                                  ),
                            );
                          }
                          return Center(child: Text(e.toString()));
                        },

                        data: (userVillas) {
                          if (kIsWeb &&
                              !_webRestoreAttempted &&
                              userVillas.isNotEmpty) {
                            Future.microtask(
                              () => _tryRestoreWebVilla(profile.id, userVillas),
                            );
                          }

                          final joinedIds =
                              userVillas.map((v) => v.villa.id).toSet();
                          final pendingRequests = joinRequestsAsync.maybeWhen(
                            data:
                                (reqs) =>
                                    reqs
                                        .where(
                                          (r) =>
                                              r.status ==
                                                  JoinRequestStatus.pending &&
                                              !joinedIds.contains(r.villaId),
                                        )
                                        .toList(),
                            orElse: () => <JoinRequestModel>[],
                          );
                          final totalItems =
                              userVillas.length + pendingRequests.length;

                          return Column(
                            children: [
                              Expanded(
                                child: RefreshIndicator(
                                  onRefresh: () async {
                                    ref.invalidate(currentUserProvider);
                                    ref.invalidate(userVillasProvider);
                                    ref.invalidate(userJoinRequestsProvider);
                                    await ref.read(userVillasProvider.future);
                                  },
                                  child:
                                      totalItems == 0
                                          ? ListView(
                                            physics:
                                                const AlwaysScrollableScrollPhysics(),
                                            children: const [
                                              SizedBox(height: 120),
                                              Center(
                                                child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      Icons.home_outlined,
                                                      size: 80,
                                                    ),
                                                    SizedBox(height: 20),
                                                    Text("No villas yet"),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          )
                                          : ListView.builder(
                                            physics:
                                                const AlwaysScrollableScrollPhysics(),
                                            itemCount: totalItems,

                                            itemBuilder: (context, index) {
                                              if (index >= userVillas.length) {
                                                final req =
                                                    pendingRequests[index -
                                                        userVillas.length];
                                                final villaTitle =
                                                    req.villaName ?? "Villa";
                                                return Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        bottom: 10,
                                                      ),
                                                  child: TactilePressScale(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          20,
                                                        ),
                                                    onTap:
                                                        () =>
                                                            _showPendingVillaDialog(
                                                              context: context,
                                                              request: req,
                                                            ),
                                                    child: Card(
                                                      margin: EdgeInsets.zero,
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 14,
                                                              vertical: 12,
                                                            ),
                                                        child: Row(
                                                          children: [
                                                            Container(
                                                              width: 68,
                                                              height: 68,
                                                              decoration: BoxDecoration(
                                                                color: Colors
                                                                    .amber
                                                                    .withValues(
                                                                      alpha:
                                                                          0.14,
                                                                    ),
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      16,
                                                                    ),
                                                              ),
                                                              child: const Icon(
                                                                Icons
                                                                    .hourglass_top_rounded,
                                                                color:
                                                                    Colors
                                                                        .amber,
                                                                size: 30,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              width: 14,
                                                            ),
                                                            Expanded(
                                                              child: Column(
                                                                crossAxisAlignment:
                                                                    CrossAxisAlignment
                                                                        .start,
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .min,
                                                                children: [
                                                                  Text(
                                                                    villaTitle,
                                                                    maxLines: 1,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis,
                                                                    style: const TextStyle(
                                                                      fontSize:
                                                                          17,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w700,
                                                                    ),
                                                                  ),
                                                                  const SizedBox(
                                                                    height: 6,
                                                                  ),
                                                                  Container(
                                                                    padding: const EdgeInsets.symmetric(
                                                                      horizontal:
                                                                          10,
                                                                      vertical:
                                                                          3,
                                                                    ),
                                                                    decoration: BoxDecoration(
                                                                      color: Colors
                                                                          .amber
                                                                          .withValues(
                                                                            alpha:
                                                                                0.16,
                                                                          ),
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                            999,
                                                                          ),
                                                                    ),
                                                                    child: const Text(
                                                                      "PENDING APPROVAL",
                                                                      style: TextStyle(
                                                                        color:
                                                                            Colors.amber,
                                                                        fontSize:
                                                                            10.5,
                                                                        fontWeight:
                                                                            FontWeight.w700,
                                                                        letterSpacing:
                                                                            0.4,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                            Icon(
                                                              Icons
                                                                  .chevron_right_rounded,
                                                              color:
                                                                  Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .onSurfaceVariant,
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              }

                                              final item = userVillas[index];
                                              final isDark =
                                                  Theme.of(
                                                    context,
                                                  ).brightness ==
                                                  Brightness.dark;
                                              final roleColor =
                                                  Theme.of(
                                                    context,
                                                  ).colorScheme.primary;

                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 10,
                                                ),
                                                child: TactilePressScale(
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  onTap: () {
                                                    _webRestoreAttempted = true;
                                                    ref
                                                        .read(
                                                          villaNavigationProvider
                                                              .notifier,
                                                        )
                                                        .setIndex(0);
                                                    ref
                                                        .read(
                                                          activeVillaProvider
                                                              .notifier,
                                                        )
                                                        .selectVilla(item);

                                                    context.push(
                                                      '/villas/${item.villa.id}',
                                                    );
                                                  },
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            20,
                                                          ),
                                                      gradient:
                                                          villaCardGradientForId(
                                                            item.villa.id,
                                                            isDark: isDark,
                                                            imageUrl:
                                                                item
                                                                    .villa
                                                                    .imageUrl,
                                                          ),
                                                      border: Border.all(
                                                        color:
                                                            isDark
                                                                ? Colors.white
                                                                    .withValues(
                                                                      alpha:
                                                                          0.10,
                                                                    )
                                                                : Theme.of(
                                                                      context,
                                                                    )
                                                                    .colorScheme
                                                                    .outline,
                                                      ),
                                                    ),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 12,
                                                          vertical: 8,
                                                        ),
                                                    child: Row(
                                                      children: [
                                                        VillaArtwork(
                                                          villaId:
                                                              item.villa.id,
                                                          imageUrl:
                                                              item
                                                                  .villa
                                                                  .imageUrl,
                                                          size: 92,
                                                        ),
                                                        const SizedBox(
                                                          width: 14,
                                                        ),
                                                        Expanded(
                                                          child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Text(
                                                                item.villa.name,
                                                                maxLines: 1,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                                style: const TextStyle(
                                                                  fontSize: 18,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                ),
                                                              ),
                                                              if (item.memberCount !=
                                                                  null) ...[
                                                                const SizedBox(
                                                                  height: 3,
                                                                ),
                                                                Text(
                                                                  "${item.memberCount} ${item.memberCount == 1 ? 'member' : 'members'}",
                                                                  style: TextStyle(
                                                                    fontSize:
                                                                        12.5,
                                                                    color:
                                                                        Theme.of(
                                                                          context,
                                                                        ).colorScheme.onSurfaceVariant,
                                                                  ),
                                                                ),
                                                              ],
                                                              const SizedBox(
                                                                height: 6,
                                                              ),
                                                              Container(
                                                                padding:
                                                                    const EdgeInsets.symmetric(
                                                                      horizontal:
                                                                          10,
                                                                      vertical:
                                                                          3,
                                                                    ),
                                                                decoration: BoxDecoration(
                                                                  color: roleColor.withValues(
                                                                    alpha:
                                                                        isDark
                                                                            ? 0.15
                                                                            : 0.12,
                                                                  ),
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        999,
                                                                      ),
                                                                ),
                                                                child: Text(
                                                                  item.role.name
                                                                      .toUpperCase(),
                                                                  style: TextStyle(
                                                                    fontSize:
                                                                        10.5,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w700,
                                                                    letterSpacing:
                                                                        0.5,
                                                                    color:
                                                                        roleColor,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                        Icon(
                                                          Icons
                                                              .chevron_right_rounded,
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .onSurfaceVariant,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                ),
                              ),

                              const SizedBox(height: 14),

                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(50),
                                    shape: const StadiumBorder(),
                                    backgroundColor:
                                        Theme.of(context).colorScheme.primary,
                                    foregroundColor:
                                        Theme.of(context).colorScheme.onPrimary,
                                  ),
                                  icon: const Icon(Icons.add),
                                  label: const Text(
                                    "Create Villa",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  onPressed:
                                      isReadOnly
                                          ? null
                                          : () {
                                            context.push('/create-villa');
                                          },
                                ),
                              ),

                              const SizedBox(height: 10),

                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(50),
                                    shape: const StadiumBorder(),
                                  ),
                                  icon: const Icon(Icons.link),
                                  label: const Text(
                                    "Join Villa",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  onPressed:
                                      isReadOnly
                                          ? null
                                          : () {
                                            context.push('/join-villa');
                                          },
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 148 + MediaQuery.paddingOf(context).bottom,
            child: IgnorePointer(
              ignoring: true,
              child: Center(
                child: AnimatedSwitcher(
                  duration:
                      MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child:
                      _showBackOnline
                          ? const BackOnlinePill(
                            key: ValueKey('back_online_pill'),
                          )
                          : const SizedBox.shrink(
                            key: ValueKey('back_online_empty'),
                          ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showPendingVillaDialog({
    required BuildContext context,
    required JoinRequestModel request,
  }) async {
    final rawName = request.villaName?.trim() ?? '';
    final villaTitle = rawName.isNotEmpty ? rawName : 'this villa';
    final palette = GlassySheetPalette.of(context, GlassySheetTone.mint);

    final shouldWithdraw = await showGlassyWaveSheet<bool>(
      context: context,
      builder:
          (sheetContext) => GlassyWaveSheet(
            tone: GlassySheetTone.mint,
            hero: VillaArtwork(villaId: request.villaId, size: 94),
            badgeIcon: Icons.schedule_rounded,
            title: 'Request pending',
            subtitleSpan: TextSpan(
              children: [
                const TextSpan(text: 'The owner of '),
                TextSpan(
                  text: villaTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: palette.title,
                  ),
                ),
                const TextSpan(
                  text: ' needs to approve your request before you can join.',
                ),
              ],
            ),
            primaryLabel: 'Close',
            onPrimaryPressed: () => Navigator.pop(sheetContext, false),
            secondaryLabel: 'Withdraw request',
            secondaryDestructive: true,
            onSecondaryPressed: () => Navigator.pop(sheetContext, true),
            onClosePressed: () => Navigator.pop(sheetContext, false),
          ),
    );

    if (shouldWithdraw != true || !mounted) return;

    try {
      await ref.read(joinRequestActionProvider).cancelMyRequest(request.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        this.context,
      ).showSnackBar(const SnackBar(content: Text("Application revoked.")));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(content: Text("Failed to revoke application: $e")),
      );
    }
  }
}
