import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../settings/villa_settings_screen.dart';
import '../widgets/villa_route_scope.dart';
import '../../../providers/active_villa_provider.dart';
import '../../../providers/activity_provider.dart';
import '../../../providers/api_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../providers/invitation_provider.dart';
import '../../../providers/refresh_provider.dart';
import '../../../providers/user_villas_provider.dart';
import '../../../providers/villa_expenses_provider.dart';
import '../../../providers/villa_join_requests_provider.dart';
import '../../../providers/villa_members_provider.dart';
import '../../../providers/villa_provider.dart';
import '../../../services/api_client.dart';
import '../villa_home/villa_home_screen.dart';
import '../people/people_screen.dart';
import '../history/history_screen.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../../core/widgets/theme_reveal_host.dart';
import '../../../providers/villa_navigation_provider.dart';

class VillaShell extends ConsumerStatefulWidget {
  const VillaShell({super.key});

  @override
  ConsumerState<VillaShell> createState() => _VillaShellState();
}

class _VillaShellState extends ConsumerState<VillaShell>
    with WidgetsBindingObserver {
  DateTime _lastInteraction = DateTime.now();
  DateTime _lastCheck = DateTime.now();
  bool _deferred = false;

  void _interact() {
    final now = DateTime.now();
    _lastInteraction = now;
    if (now.difference(_lastCheck).inSeconds >= 30) {
      unawaited(_syncIfNeeded(fromTimer: true));
    }
  }

  Future<void> _tick() async {
    final now = DateTime.now();
    final idle = now.difference(_lastInteraction).inMinutes;
    final interval =
        idle >= 5
            ? 120
            : idle >= 1
            ? 60
            : 30;
    if (now.difference(_lastCheck).inSeconds < interval - 1) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final id = ref.read(activeVillaProvider)?.villa.id;
    if (uid == null ||
        id == null ||
        ref.read(apiClientProvider).isInOutageCooldown) {
      return;
    }
    // Coordinate automatic checks only. Never defer twice.
    if (kIsWeb) {
      try {
        final storage = SharedPreferencesAsync();
        final key = 'fl_poll:${('$uid:$id').hashCode}';
        final previous = await storage.getInt(key) ?? 0;
        final age = now.millisecondsSinceEpoch - previous;
        if (!_deferred && age >= 0 && age < 15000) {
          _deferred = true;
          return;
        }
        await storage.setInt(key, now.millisecondsSinceEpoch);
      } catch (_) {
        /* Restricted browser storage. Poll independently. */
      }
    }
    if (!mounted ||
        _syncTimer == null ||
        FirebaseAuth.instance.currentUser?.uid != uid ||
        ref.read(activeVillaProvider)?.villa.id != id) {
      return;
    }
    _deferred = false;
    await _syncIfNeeded(fromTimer: true);
  }

  Timer? _syncTimer;
  bool _syncing = false;
  final Set<int> _mountedTabs = {0};
  String? _mountedVillaId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startSyncTimer();
  }

  void _startSyncTimer() {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      unawaited(_tick());
    });
  }

  void _stopSyncTimer() {
    _syncTimer?.cancel();
    _syncTimer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _lastInteraction = DateTime.now();
      _startSyncTimer();
      _syncIfNeeded();
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        unawaited(ref.read(appRefreshProvider).reconcilePendingOperations(uid));
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _stopSyncTimer();
    }
  }

  bool _stillViewing(String villaId) =>
      mounted &&
      !ref.read(activeVillaProvider.notifier).isLeaving &&
      ref.read(activeVillaProvider)?.villa.id == villaId;

  Future<void> _syncIfNeeded({bool fromTimer = false}) async {
    if (!mounted || _syncing) return;
    if (fromTimer && ref.read(apiClientProvider).isInOutageCooldown) return;
    final activeVilla = ref.read(activeVillaProvider);
    if (activeVilla == null || ref.read(activeVillaProvider.notifier).isLeaving) return;

    final villaId = activeVilla.villa.id;
    _lastCheck = DateTime.now();
    _syncing = true;
    try {
      final activityService = ref.read(activityServiceProvider);
      final prevPayload = activityService.latestHomePayload(villaId);
      final prevVersion = prevPayload?.ledgerVersion;
      final prevPeopleVersion = prevPayload?.peopleVersion;
      final latest = await activityService.getVillaHome(villaId);

      if (!_stillViewing(villaId)) return;
      final ledgerChanged =
          prevVersion != null && latest.ledgerVersion != prevVersion;
      final peopleChanged =
          prevPeopleVersion != null &&
          latest.peopleVersion != prevPeopleVersion;

      if (ledgerChanged) {
        // The home stream has already published the new balance.
        ref
            .read(villaExpensesProvider(villaId).notifier)
            .refreshIfLoaded(villaId);
        ref.read(activityHistoryProvider.notifier).refreshIfLoaded(villaId);
        ref.invalidate(villaMembersProvider);
        ref.invalidate(userVillasProvider);

        final villas = await ref.read(villaRepositoryProvider).getUserVillas();
        if (!_stillViewing(villaId)) return;
        final match = villas.where((v) => v.villa.id == villaId).toList();
        if (match.isEmpty) {
          _exitDeletedVilla();
          return;
        }
        ref.read(activeVillaProvider.notifier).selectVilla(match.first);
      }
      if (peopleChanged) {
        ref.invalidate(villaJoinRequestsProvider);
        ref.invalidate(villaInvitationsProvider(villaId));
      }
    } on ApiException catch (e) {
      if (e.code == 'NOT_VILLA_MEMBER' && _stillViewing(villaId)) {
        _exitDeletedVilla();
      }
    } catch (_) {
      // Ignore transient background sync failures; manual pull-to-refresh still works.
    } finally {
      _syncing = false;
    }
  }

  void _exitDeletedVilla() {
    ref.read(activeVillaProvider.notifier).clearVilla();
    ref.invalidate(userVillasProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("This villa is no longer active.")),
    );
    context.go('/dashboard');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopSyncTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final villa = ref.watch(activeVillaProvider);

    final currentIndex = ref.watch(villaNavigationProvider);

    final villaId = villa?.villa.id;
    if (villaId != _mountedVillaId) {
      _mountedVillaId = villaId;
      _mountedTabs
        ..clear()
        ..add(currentIndex);
    } else {
      _mountedTabs.add(currentIndex);
    }

    final pages = [
      _mountedTabs.contains(0)
          ? const VillaHomeScreen()
          : const SizedBox.shrink(),

      _mountedTabs.contains(1) ? const PeopleScreen() : const SizedBox.shrink(),

      _mountedTabs.contains(2)
          ? HistoryScreen(villaId: villaId ?? "")
          : const SizedBox.shrink(),

      _mountedTabs.contains(3)
          ? const VillaSettingsScreen()
          : const SizedBox.shrink(),
    ];

    return Listener(
      onPointerDown: (_) => _interact(),
      onPointerSignal: (_) => _interact(),
      child: Scaffold(
        extendBody: true,

        appBar: AppBar(
          title: Text(villa?.villa.name ?? "Villa"),

          leading: IconButton(
            icon: const Icon(Icons.arrow_back),

            onPressed: () => VillaExitScope.back(context, ref),
          ),

          actions: const [ThemeToggleButton(), SizedBox(width: 4)],
        ),

        body: IndexedStack(index: currentIndex, children: pages),

        bottomNavigationBar: _FloatingGlassNavBar(
          currentIndex: currentIndex,
          onSelected: (index) {
            ref.read(villaNavigationProvider.notifier).setIndex(index);
          },
        ),
      ),
    );
  }
}

class _FloatingGlassNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelected;

  const _FloatingGlassNavBar({
    required this.currentIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = const [
      (
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Home',
      ),
      (
        icon: Icons.people_outline,
        activeIcon: Icons.people_rounded,
        label: 'People',
      ),
      (
        icon: Icons.history_outlined,
        activeIcon: Icons.history_rounded,
        label: 'History',
      ),
      (
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings_rounded,
        label: 'Villa',
      ),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: LiquidGlassContainer(
          borderRadius: BorderRadius.circular(28),
          blurSigma: 20,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final selected = index == currentIndex;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => onSelected(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color:
                          selected
                              ? scheme.primary.withValues(alpha: 0.16)
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          selected ? item.activeIcon : item.icon,
                          size: 22,
                          color:
                              selected
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color:
                                selected
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
