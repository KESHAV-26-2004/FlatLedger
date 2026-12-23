import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../../core/widgets/theme_reveal_host.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../../models/payment_model.dart';
import '../../../../models/person_detail_args.dart';
import '../../../../providers/active_villa_provider.dart';
import '../../../../providers/current_user_provider.dart';
import '../../../../providers/personal_ledger_provider.dart';
import '../../../../providers/villa_members_provider.dart';
import '../payment/widgets/payment_transfer_visual.dart';
import 'widgets/person_action_button.dart';

class PersonDetailScreen extends ConsumerStatefulWidget {
  final PersonDetailArgs args;

  const PersonDetailScreen({
    super.key,
    required this.args,
  });

  @override
  ConsumerState<PersonDetailScreen> createState() => _PersonDetailScreenState();
}

class _PersonDetailScreenState extends ConsumerState<PersonDetailScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _refreshSpinController;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _refreshSpinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );

    Future.microtask(() {
      if (!mounted) return;
      final ledgerArgs = _currentArgs();
      if (ledgerArgs != null) {
        ref
            .read(personPaymentTransactionsProvider.notifier)
            .loadInitial(ledgerArgs);
      }
    });
  }

  @override
  void dispose() {
    _refreshSpinController.dispose();
    super.dispose();
  }

  PersonLedgerArgs? _currentArgs() {
    final activeVilla = ref.read(activeVillaProvider);
    final currentUser = FirebaseAuth.instance.currentUser;

    if (activeVilla == null || currentUser == null) {
      return null;
    }

    return PersonLedgerArgs(
      villaId: activeVilla.villa.id,
      currentUserId: currentUser.uid,
      otherUserId: widget.args.userId,
      name: widget.args.name,
    );
  }

  String? _resolveOtherPhotoUrl(String villaId, String userId) {
    final members =
        ref.watch(villaMembersByVillaIdProvider(villaId)).asData?.value;
    if (members != null) {
      for (final m in members) {
        if (m.user.id == userId) {
          return m.user.photoUrl;
        }
      }
    }
    return ref.watch(userByIdProvider(userId)).asData?.value?.photoUrl;
  }

  @override
  Widget build(BuildContext context) {
    final activeVilla = ref.watch(activeVillaProvider);

    if (activeVilla == null) {
      return const Scaffold(
        body: Center(
          child: Text('No villa selected'),
        ),
      );
    }

    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(
          child: Text('User not logged in'),
        ),
      );
    }

    final ledgerArgs = PersonLedgerArgs(
      villaId: activeVilla.villa.id,
      currentUserId: currentUser.uid,
      otherUserId: widget.args.userId,
      name: widget.args.name,
    );

    final ledger = ref.watch(personalLedgerProvider(ledgerArgs));
    final transactionState = ref.watch(personPaymentTransactionsProvider);
    final otherPhotoUrl =
        _resolveOtherPhotoUrl(activeVilla.villa.id, widget.args.userId);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1C2531) : Colors.white;
    final borderColor =
        isDark ? Colors.white.withValues(alpha: 0.11) : const Color(0xFFCBD5E0);
    final muted = isDark ? const Color(0xFFA0AEC0) : const Color(0xFF576881);
    final mint = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF087871);
    final red = isDark ? const Color(0xFFFC9295) : const Color(0xFFB93645);
    final bgColor = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(activeVilla.villa.name),
        actions: const [
          ThemeToggleButton(),
          SizedBox(width: 4),
        ],
      ),
      body: ledger.when(
        loading: () {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                ShimmerListCard(height: 150),
                SizedBox(height: 14),
                ShimmerListCard(height: 86),
                SizedBox(height: 16),
                ShimmerListCard(),
              ],
            ),
          );
        },
        error: (e, _) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline_rounded, size: 40, color: muted),
                  const SizedBox(height: 12),
                  Text(e.toString(), textAlign: TextAlign.center),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () => _refresh(ledgerArgs),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
        data: (data) {
          final summary = data.summary;
          final isDebt = summary.netBalance < 0;
          final isCredit = summary.netBalance > 0;
          final heroTint =
              isDebt ? const Color(0xFFFC8181) : const Color(0xFF4FD1C5);
          final netColor = isDebt ? red : mint;

          final netFormatted = isDebt
              ? formatPaymentRupees(summary.netBalance)
              : isCredit
                  ? formatPaymentRupees(summary.netBalance, includePlusSign: true)
                  : formatPaymentRupees(0);

          final netSubtitle = isDebt
              ? 'You owe ${data.name}'
              : isCredit
                  ? '${data.name} owes you'
                  : 'All settled';

          return RefreshIndicator(
            onRefresh: () => _refresh(ledgerArgs),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                32 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Member identity row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: borderColor, width: 1.5),
                        ),
                        child: UserAvatar(
                          name: data.name,
                          photoUrl: otherPhotoUrl,
                          radius: 27,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.7,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Villa member',
                              style: TextStyle(
                                fontSize: 14,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh balance',
                        onPressed:
                            _refreshing ? null : () => _refresh(ledgerArgs),
                        color: muted,
                        icon: RotationTransition(
                          turns: _refreshSpinController,
                          child: const Icon(Icons.refresh_rounded),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // Net balance hero card with silk wave backdrop
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(25),
                      color: bgColor,
                      border: Border.all(
                        color: Color.lerp(borderColor, heroTint, 0.36)!,
                      ),
                      gradient: RadialGradient(
                        center: const Alignment(0, 1.05),
                        radius: 1.15,
                        colors: [
                          heroTint.withValues(alpha: isDark ? 0.16 : 0.13),
                          bgColor,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0A4544)
                              .withValues(alpha: isDark ? 0.14 : 0.07),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: -14,
                          height: 112,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: isDark ? 0.36 : 0.28,
                              child: ColorFiltered(
                                colorFilter: ColorFilter.mode(
                                  heroTint,
                                  BlendMode.srcATop,
                                ),
                                child: Image.asset(
                                  'assets/sheets/silk.webp',
                                  fit: BoxFit.cover,
                                  alignment: Alignment.bottomCenter,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 25, 20, 29),
                          child: Center(
                            child: Column(
                              children: [
                                Text(
                                  'NET BALANCE',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    letterSpacing: 1.75,
                                    fontWeight: FontWeight.w600,
                                    color: muted,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  netFormatted,
                                  style: TextStyle(
                                    fontSize: 40,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -1.3,
                                    height: 1.24,
                                    color: netColor,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  netSubtitle,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Separate receivable and payable twins
                  Row(
                    children: [
                      Expanded(
                        child: _twinMetricCard(
                          cardColor: cardColor,
                          borderColor: borderColor,
                          icon: Icons.south_west_rounded,
                          label: 'They owe you',
                          amount: summary.theyOwe,
                          accent: mint,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _twinMetricCard(
                          cardColor: cardColor,
                          borderColor: borderColor,
                          icon: Icons.north_east_rounded,
                          label: 'You owe',
                          amount: summary.youOwe,
                          accent: red,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  PersonActionButton(
                    theyOwe: summary.theyOwe,
                    youOwe: summary.youOwe,
                    obligations: data.obligations,
                    villaId: activeVilla.villa.id,
                    userId: data.userId,
                    userName: data.name,
                    onPaymentDone: () {
                      _refresh(ledgerArgs);
                    },
                  ),

                  const SizedBox(height: 28),
                  const Text(
                    'Transactions',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _paymentTransactions(
                    state: transactionState,
                    ledgerArgs: ledgerArgs,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    mint: mint,
                    muted: muted,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _refresh(PersonLedgerArgs ledgerArgs) async {
    if (_refreshing) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() => _refreshing = true);
    if (!reduceMotion) {
      _refreshSpinController.repeat();
    }
    try {
      ref.invalidate(personalLedgerProvider(ledgerArgs));
      await ref
          .read(personPaymentTransactionsProvider.notifier)
          .refresh(ledgerArgs);
    } finally {
      if (mounted) {
        _refreshSpinController.stop();
        _refreshSpinController.value = 0;
        setState(() => _refreshing = false);
      }
    }
  }

  Widget _paymentTransactions({
    required PersonPaymentTransactionsState state,
    required PersonLedgerArgs ledgerArgs,
    required Color cardColor,
    required Color borderColor,
    required Color mint,
    required Color muted,
  }) {
    if (state.loading && state.payments.isEmpty) {
      return const Column(
        children: [
          ShimmerListCard(),
          SizedBox(height: 10),
          ShimmerListCard(),
        ],
      );
    }

    if (state.payments.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 26),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: mint.withValues(alpha: 0.13),
              ),
              child: Icon(Icons.history_rounded, size: 21, color: mint),
            ),
            const SizedBox(height: 10),
            const Text(
              'No transactions yet',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Payments with ${ledgerArgs.name} will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: muted,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < state.payments.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: borderColor,
                  ),
                _paymentTile(
                  payment: state.payments[i],
                  ledgerArgs: ledgerArgs,
                  mint: mint,
                  muted: muted,
                ),
              ],
            ],
          ),
        ),
        if (state.hasMore)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: Material(
                color: cardColor,
                shape: StadiumBorder(
                  side: BorderSide(color: borderColor),
                ),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: state.loading
                      ? null
                      : () {
                          ref
                              .read(personPaymentTransactionsProvider.notifier)
                              .loadMore(ledgerArgs);
                        },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: state.loading
                        ? [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: mint,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Loading…',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: muted,
                              ),
                            ),
                          ]
                        : [
                            Text(
                              'Show more',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: mint,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: mint,
                            ),
                          ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _paymentTile({
    required PaymentModel payment,
    required PersonLedgerArgs ledgerArgs,
    required Color mint,
    required Color muted,
  }) {
    final isOutgoing = payment.fromUserId == ledgerArgs.currentUserId;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: mint.withValues(alpha: 0.13),
            ),
            child: Icon(
              isOutgoing ? Icons.north_east_rounded : Icons.south_west_rounded,
              size: 20,
              color: mint,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Payment',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isOutgoing
                      ? 'You paid ${ledgerArgs.name}'
                      : '${ledgerArgs.name} paid you',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            formatPaymentRupees(payment.amount),
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _twinMetricCard({
    required Color cardColor,
    required Color borderColor,
    required IconData icon,
    required String label,
    required double amount,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: accent),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            formatPaymentRupees(amount),
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
