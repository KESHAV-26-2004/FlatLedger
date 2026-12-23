import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../help/help_screen.dart';

import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../models/role.dart';
import '../../../models/user_villa_model.dart';
import '../../../providers/active_villa_provider.dart';
import '../../../providers/membership_provider.dart';
import '../../../providers/obligation_provider.dart';
import '../../../providers/profile_action_provider.dart';
import '../../../providers/villa_navigation_provider.dart';
import '../../../providers/villa_provider.dart';

/// Opens the Account Deletion eligibility review sheet matching Account-2 &
/// Account-3 references while strictly enforcing live server/provider checks.
Future<void> showAccountDeletionSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AccountDeletionSheet(),
  );
}

class _DeletionEligibility {
  final bool balancesVerified;
  final bool allBalancesSettled;
  final UserVillaModel? unsettledVilla;
  final bool ownershipVerified;
  final bool ownershipCleared;
  final List<UserVillaModel> blockingOwnedVillas;

  const _DeletionEligibility({
    required this.balancesVerified,
    required this.allBalancesSettled,
    required this.unsettledVilla,
    required this.ownershipVerified,
    required this.ownershipCleared,
    required this.blockingOwnedVillas,
  });

  bool get isEligible =>
      balancesVerified &&
      ownershipVerified &&
      allBalancesSettled &&
      ownershipCleared;
}

class _AccountDeletionSheet extends ConsumerStatefulWidget {
  const _AccountDeletionSheet();

  @override
  ConsumerState<_AccountDeletionSheet> createState() =>
      _AccountDeletionSheetState();
}

class _AccountDeletionSheetState extends ConsumerState<_AccountDeletionSheet> {
  bool _loading = true;
  String? _loadError;
  _DeletionEligibility? _eligibility;
  bool _confirmedPermanent = false;
  bool _deleting = false;
  String? _deleteError;

  @override
  void initState() {
    super.initState();
    _checkEligibility();
  }

  Future<void> _checkEligibility() async {
    setState(() {
      _loading = true;
      _loadError = null;
      _deleteError = null;
    });

    try {
      final villaRepo = ref.read(villaRepositoryProvider);
      final obligationRepo = ref.read(obligationRepositoryProvider);
      final membershipRepo = ref.read(membershipRepositoryProvider);

      final villas = await villaRepo
          .getUserVillas()
          .timeout(const Duration(seconds: 25));

      final checks = await Future.wait(
        villas.map((uv) async {
          final summaryFuture = obligationRepo
              .getVillaBalanceSummary(uv.villa.id)
              .timeout(const Duration(seconds: 25));

          int? memberCount = uv.memberCount;
          if (uv.role == VillaRole.owner && memberCount == null) {
            final members = await membershipRepo
                .getVillaMemberProfiles(uv.villa.id)
                .timeout(const Duration(seconds: 25));
            memberCount = members.length;
          }

          final summary = await summaryFuture;
          return (
            villa: uv,
            summary: summary,
            memberCount: memberCount,
          );
        }),
      );

      UserVillaModel? unsettledVilla;
      var allSettled = true;
      final blockingOwned = <UserVillaModel>[];

      for (final item in checks) {
        final hasActiveOwed =
            item.summary.peopleWhoOweMe.any((p) => p.owesMe >= 0.01) ||
                item.summary.peopleIOwe.any((p) => p.iOwe >= 0.01);
        if (hasActiveOwed) {
          allSettled = false;
          unsettledVilla ??= item.villa;
        }

        if (item.villa.role == VillaRole.owner &&
            (item.memberCount ?? 1) > 1) {
          blockingOwned.add(item.villa);
        }
      }

      if (!mounted) return;
      setState(() {
        _loading = false;
        _eligibility = _DeletionEligibility(
          balancesVerified: true,
          allBalancesSettled: allSettled,
          unsettledVilla: unsettledVilla,
          ownershipVerified: true,
          ownershipCleared: blockingOwned.isEmpty,
          blockingOwnedVillas: blockingOwned,
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError =
            "Unable to verify your balances and villa ownership right now.";
        _eligibility = null;
      });
    }
  }

  void _navigateToVilla(UserVillaModel uv, {required int tabIndex}) {
    ref.read(activeVillaProvider.notifier).selectVilla(uv);
    ref.read(villaNavigationProvider.notifier).setIndex(tabIndex);
    Navigator.of(context).pop();
    context.go('/villas/${uv.villa.id}');
  }

  Future<void> _performDelete() async {
    if (_deleting || !(_eligibility?.isEligible ?? false) || !_confirmedPermanent) {
      return;
    }

    setState(() {
      _deleting = true;
      _deleteError = null;
    });

    try {
      await ref.read(profileActionProvider).deleteAccount();
      if (!mounted) return;
      Navigator.of(context).pop();
      context.go('/login');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _deleting = false;
        _deleteError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF1A222B) : Colors.white;
    final borderColor = isDark ? const Color(0x1AFFFFFF) : scheme.outline;
    final dangerBg = scheme.error.withValues(alpha: isDark ? 0.16 : 0.12);
    final dangerFg = isDark ? scheme.error : Colors.red.shade700;
    final okColor = isDark ? Colors.greenAccent : Colors.green.shade700;
    const warnColor = Colors.orangeAccent;

    final elig = _eligibility;
    final isBlocked = elig != null && !elig.isEligible;
    final isEligible = elig != null && elig.isEligible;

    final ownedBlocker =
        (elig?.blockingOwnedVillas.isNotEmpty ?? false)
            ? elig!.blockingOwnedVillas.first
            : null;
    final manageTarget = ownedBlocker ?? elig?.unsettledVilla;

    final missingCount = elig == null
        ? 0
        : (elig.allBalancesSettled ? 0 : 1) + (elig.ownershipCleared ? 0 : 1);

    return Center(
      heightFactor: 1.0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Header icons row
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dangerBg,
                      ),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        color: dangerFg,
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: IconButton(
                        tooltip: "Close",
                        style: IconButton.styleFrom(
                          backgroundColor: scheme.surfaceContainerHighest,
                        ),
                        onPressed: _deleting
                            ? null
                            : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Title + description
                Text(
                  _loading
                      ? "Checking account requirements"
                      : (_loadError != null
                          ? "Couldn't verify account"
                          : (isEligible
                              ? "Delete account?"
                              : "Before you delete")),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _loading
                      ? "Verifying your villa balances and ownership status before proceeding."
                      : (_loadError != null
                          ? _loadError!
                          : (isEligible
                              ? "Deletion is permanent. Your sign-in and profile details will be removed. Shared records and names in past activity may remain visible."
                              : (missingCount == 1
                                  ? "You have one requirement left. Review your villa settings before you continue."
                                  : "Complete the requirements below before deleting your account."))),
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),

                // Checklist Card
                if (_loading)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: borderColor),
                    ),
                    child: const Column(
                      children: [
                        Row(
                          children: [
                            ShimmerSkeleton.circle(size: 26),
                            SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ShimmerSkeleton(width: 140, height: 14),
                                  SizedBox(height: 6),
                                  ShimmerSkeleton(width: 180, height: 11),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16),
                        Divider(height: 1),
                        SizedBox(height: 16),
                        Row(
                          children: [
                            ShimmerSkeleton.circle(size: 26),
                            SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ShimmerSkeleton(width: 140, height: 14),
                                  SizedBox(height: 6),
                                  ShimmerSkeleton(width: 180, height: 11),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else if (elig != null)
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: borderColor),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        _RequirementRow(
                          icon: elig.allBalancesSettled
                              ? Icons.check_circle_outline_rounded
                              : Icons.error_outline_rounded,
                          iconColor:
                              elig.allBalancesSettled ? okColor : warnColor,
                          title: "All balances settled",
                          subtitle: elig.allBalancesSettled
                              ? "No outstanding payments"
                              : (elig.unsettledVilla != null
                                  ? "Unsettled balance in ${elig.unsettledVilla!.villa.name}."
                                  : "Settle all balances across your villas first."),
                          showChevron: !elig.allBalancesSettled &&
                              elig.unsettledVilla != null,
                          onTap: !elig.allBalancesSettled &&
                                  elig.unsettledVilla != null
                              ? () => _navigateToVilla(
                                    elig.unsettledVilla!,
                                    tabIndex: 0,
                                  )
                              : null,
                        ),
                        Divider(height: 1, color: borderColor),
                        _RequirementRow(
                          icon: elig.ownershipCleared
                              ? Icons.check_circle_outline_rounded
                              : Icons.error_outline_rounded,
                          iconColor:
                              elig.ownershipCleared ? okColor : warnColor,
                          title: elig.ownershipCleared
                              ? "Ownership cleared"
                              : "Villa ownership",
                          subtitle: elig.ownershipCleared
                              ? "You own no active multi-member villas."
                              : (elig.blockingOwnedVillas.length == 1
                                  ? "You still own ${elig.blockingOwnedVillas.first.villa.name}."
                                  : "You still own ${elig.blockingOwnedVillas.length} active villas with members."),
                          showChevron:
                              !elig.ownershipCleared && ownedBlocker != null,
                          onTap: !elig.ownershipCleared && ownedBlocker != null
                              ? () => _navigateToVilla(
                                    ownedBlocker,
                                    tabIndex: 3,
                                  )
                              : null,
                        ),
                      ],
                    ),
                  ),

                if (isBlocked) ...[
                  const SizedBox(height: 16),
                  Text(
                    !elig.ownershipCleared
                        ? "You can't delete your account while you own an active villa with other members."
                        : "Settle all pending dues and receivables across your villas before deleting your account.",
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],

                if (isBlocked || _loadError != null)
                  TextButton(
                    onPressed: () => openHelp(context, HelpPage.deletion),
                    child: const Text('Get help with account deletion'),
                  ),
                if (isEligible) ...[
                  const SizedBox(height: 16),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _deleting
                        ? null
                        : () {
                            setState(() {
                              _confirmedPermanent = !_confirmedPermanent;
                            });
                          },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        children: [
                          Checkbox(
                            value: _confirmedPermanent,
                            activeColor: scheme.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                            onChanged: _deleting
                                ? null
                                : (v) => setState(
                                      () => _confirmedPermanent = v == true,
                                    ),
                          ),
                          const Expanded(
                            child: Text(
                              "I understand this is permanent.",
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                if (_deleteError != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: dangerBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _deleteError!,
                      style: TextStyle(color: dangerFg, fontSize: 13),
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // Primary Action
                if (_loadError != null)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: const StadiumBorder(),
                        backgroundColor: scheme.primary,
                        foregroundColor: scheme.onPrimary,
                      ),
                      onPressed: _checkEligibility,
                      child: const Text(
                        "Retry verification",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                else if (isBlocked && manageTarget != null)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: const StadiumBorder(),
                        backgroundColor: scheme.primary,
                        foregroundColor: scheme.onPrimary,
                      ),
                      icon: const Icon(Icons.home_outlined),
                      label: Text(
                        "Manage ${manageTarget.villa.name}",
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () => _navigateToVilla(
                        manageTarget,
                        tabIndex: ownedBlocker != null ? 3 : 0,
                      ),
                    ),
                  )
                else if (isEligible)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: const StadiumBorder(),
                        backgroundColor: Colors.red.shade600,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            Colors.red.shade600.withValues(alpha: 0.35),
                        disabledForegroundColor:
                            Colors.white.withValues(alpha: 0.6),
                      ),
                      onPressed: (_confirmedPermanent && !_deleting)
                          ? _performDelete
                          : null,
                      child: _deleting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              "Delete my account",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),

                const SizedBox(height: 8),

                Center(
                  child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(120, 48),
                    ),
                    onPressed:
                        _deleting ? null : () => Navigator.of(context).pop(),
                    child: Text(
                      isEligible ? "Keep my account" : "Cancel",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RequirementRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool showChevron;
  final VoidCallback? onTap;

  const _RequirementRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.showChevron,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (showChevron)
              Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }
}
