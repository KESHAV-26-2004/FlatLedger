import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/app_status_banner.dart';
import '../../../core/widgets/server_unavailable_view.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../providers/active_villa_provider.dart';
import '../../../providers/activity_provider.dart';
import '../../../providers/balance_provider.dart';
import '../../../providers/obligation_provider.dart';
import '../../../providers/refresh_provider.dart';
import 'widgets/villa_header.dart';
import 'widgets/balance_card.dart';
import 'widgets/quick_actions.dart';
import 'widgets/people_balance_section.dart';
import 'widgets/activity_section.dart';

class VillaHomeScreen extends ConsumerStatefulWidget {
  const VillaHomeScreen({
    super.key,
  });

  @override
  ConsumerState<VillaHomeScreen> createState() => _VillaHomeScreenState();
}

class _VillaHomeScreenState extends ConsumerState<VillaHomeScreen> {
  bool _showBackOnline = false;
  Timer? _backOnlineTimer;

  @override
  void dispose() {
    _backOnlineTimer?.cancel();
    super.dispose();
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

  Future<bool> _reconnectBalance(String villaId) async {
    try {
      await ref
          .read(obligationRepositoryProvider)
          .getVillaBalanceSummary(villaId);
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await ref.read(appRefreshProvider).reconcilePendingOperations(uid);
      }
      if (!mounted) return false;
      _showBackOnlineConfirmation();
      ref.read(appRefreshProvider).refreshVilla(villaId);
      return true;
    } catch (_) {
      return false;
    }
  }

  String _formatFreshnessAge(DateTime? fetchedAt) {
    if (fetchedAt == null) return 'cached';
    final diff = DateTime.now().difference(fetchedAt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final activeVilla = ref.watch(activeVillaProvider);

    if (activeVilla == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            "No villa selected",
          ),
        ),
      );
    }

    final balance = ref.watch(
      villaBalanceProvider(
        activeVilla.villa.id,
      ),
    );
    final homeState = ref.watch(homeActivityProvider);
    final showStaleNotice =
        homeState.villaId == activeVilla.villa.id &&
        homeState.fromCache &&
        homeState.refreshFailed;

    if (balance.hasError && isServerUnavailableError(balance.error!)) {
      return SafeArea(
        bottom: false,
        child: ServerUnavailableView(
          onReconnect: () => _reconnectBalance(activeVilla.villa.id),
        ),
      );
    }

    final bottomClearance = 20 + MediaQuery.paddingOf(context).bottom;

    return SafeArea(
        bottom: false,
        child: Stack(
          alignment: Alignment.topLeft,
          children: [
            RefreshIndicator(
              onRefresh: () async {
            ref
                .read(appRefreshProvider)
                .refreshVilla(
              activeVilla.villa.id,
            );
            await ref.read(
              villaBalanceProvider(activeVilla.villa.id).future,
            );
          },

          child: SingleChildScrollView(
          physics:
          const AlwaysScrollableScrollPhysics(),

          padding:
          EdgeInsets.fromLTRB(20, 20, 20, bottomClearance),


          child:

          Column(

            crossAxisAlignment:
            CrossAxisAlignment.start,


            children:[


              VillaHeader(
                userVilla: activeVilla,
              ),

              const SizedBox(
                height: 12,
              ),

              const MaintenanceBanner(),

              if (showStaleNotice) ...[
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => ref
                      .read(appRefreshProvider)
                      .refreshVilla(activeVilla.villa.id),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          homeState.isOfflineError
                              ? Icons.wifi_off_rounded
                              : Icons.cloud_off_rounded,
                          size: 16,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Cached balance (${_formatFreshnessAge(homeState.fetchedAt)}) · Tap to refresh',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ),
                        Icon(
                          Icons.refresh_rounded,
                          size: 16,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(
                height: 8,
              ),



              balance.when(

                loading: (){

                  return const ShimmerSkeleton(
                    width: double.infinity,
                    height: 155,
                    borderRadius: BorderRadius.all(Radius.circular(24)),
                  );

                },


                error:(e,_){
                  return Text(
                    e.toString(),
                  );
                },


                data:(summary){

                  return BalanceCard(
                    summary: summary,
                  );

                },

              ),



              const SizedBox(
                height:20,
              ),



              QuickActions(
                villaId: activeVilla.villa.id,
              ),



              const SizedBox(
                height:25,
              ),



              balance.when(

                loading:(){

                  return const SizedBox();

                },


                error:(e,_){
                  return Text(
                    e.toString(),
                  );
                },


                data:(summary){

                  return PeopleBalanceSection(
                    summary: summary,
                  );

                },

              ),



              const SizedBox(
                height:15,
              ),

              ActivitySection(
                villaId: activeVilla.villa.id,
              ),

            ],

          ),

        ),

      ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 112 + MediaQuery.paddingOf(context).bottom,
              child: IgnorePointer(
                ignoring: true,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: _showBackOnline
                        ? const BackOnlinePill(key: ValueKey('villa_back_online'))
                        : const SizedBox.shrink(key: ValueKey('villa_back_online_empty')),
                  ),
                ),
              ),
            ),
          ],
        ),

    );

  }

}