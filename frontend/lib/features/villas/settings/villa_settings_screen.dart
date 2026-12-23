import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/widgets/glassy_wave_sheet.dart';
import '../../../core/widgets/villa_artwork.dart';
import '../../../models/role.dart';
import '../../../providers/active_villa_provider.dart';
import '../../../providers/balance_provider.dart';
import '../../../providers/user_villas_provider.dart';
import '../../../providers/villa_action_provider.dart';
import '../../../providers/villa_members_provider.dart';
import '../../../providers/villa_navigation_provider.dart';
import '../../personal_settings/personal_settings_screen.dart';

class VillaSettingsScreen extends ConsumerWidget {
  const VillaSettingsScreen({
    super.key,
  });

  @override
  Widget build(
      BuildContext context,
      WidgetRef ref,
      ) {
    final activeVilla = ref.watch(activeVillaProvider);
    final userVillasAsync = ref.watch(userVillasProvider);

    final latestVillas = userVillasAsync.asData?.value;
    final matched = (activeVilla != null && latestVillas != null)
        ? latestVillas
            .where((uv) => uv.villa.id == activeVilla.villa.id)
            .firstOrNull
        : null;
    final villa = matched?.villa ?? activeVilla?.villa;
    final role = matched?.role ?? activeVilla?.role;
    final isOwner = role == VillaRole.owner;
    final membersAsync = ref.watch(villaMembersProvider);
    final memberCount = membersAsync.asData?.value.length;

    final bottomClearance = 20 + MediaQuery.paddingOf(context).bottom;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(userVillasProvider);
        ref.invalidate(villaMembersProvider);
        await ref.read(userVillasProvider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(20, 14, 20, bottomClearance),
        children: [

        const Text(
          "Villa Settings",
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 16),

        _VillaInformationCard(
          villaName: villa?.name ?? "Villa",
          villaId: villa?.id ?? "",
          imageUrl: villa?.imageUrl,
          roleLabel: role?.name.toUpperCase() ?? "MEMBER",
          memberCount: memberCount,
          isOwner: isOwner,
          onChangeIconTap: isOwner && villa != null
              ? () {
                  _showChooseVillaIconSheet(
                    context: context,
                    villaId: villa.id,
                    villaName: villa.name,
                    currentImageUrl: villa.imageUrl,
                  );
                }
              : null,
          onChangeNameTap: isOwner && villa != null
              ? () {
                  _showRenameVillaSheet(
                    context: context,
                    villaId: villa.id,
                    currentName: villa.name,
                    imageUrl: villa.imageUrl,
                  );
                }
              : null,
        ),

        const SizedBox(height: 30),

        // =========================================================
        // RELATED SETTINGS
        // =========================================================

        const Text(
          "Related settings",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        Card(
          child: Column(
            children: [

              ListTile(
                leading: const Icon(
                  Icons.palette_outlined,
                ),

                title: const Text(
                  "Appearance",
                ),

                subtitle: const Text(
                  "Theme and display preferences",
                ),

                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                ),

                onTap: () {
                  context.push(
                    '/personal-settings',
                    extra: PersonalSettingHighlight.appearance,
                  );
                },
              ),

              const Divider(
                height: 1,
              ),

              ListTile(
                leading: const Icon(
                  Icons.person_outline,
                ),

                title: const Text(
                  "Profile & account",
                ),

                subtitle: const Text(
                  "Manage your personal information",
                ),

                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                ),

                onTap: () {
                  context.push(
                    '/personal-settings',
                    extra: PersonalSettingHighlight.profile,
                  );
                },
              ),

            ],
          ),
        ),

        const SizedBox(height: 20),

        const Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 4,
          ),
          child: Text(
            "These settings belong to your personal account and apply across your FlatLedger experience.",
            style: TextStyle(
              fontSize: 13,
            ),
          ),
        ),

        if (villa != null && (isOwner || villa.deletionRequest != null)) ...[
          const SizedBox(height: 30),
          _VillaDeletionSection(
            villaId: villa.id,
            villaName: villa.name,
            imageUrl: villa.imageUrl,
            isOwner: isOwner,
            deletionRequest: villa.deletionRequest,
          ),
        ],
      ],
      ),
    );
  }

  void _showRenameVillaSheet({
    required BuildContext context,
    required String villaId,
    required String currentName,
    required String? imageUrl,
  }) {
    showGlassyWaveSheet<void>(
      context: context,
      builder: (_) => _RenameVillaSheet(
        villaId: villaId,
        currentName: currentName,
        imageUrl: imageUrl,
      ),
    );
  }

  void _showChooseVillaIconSheet({
    required BuildContext context,
    required String villaId,
    required String villaName,
    required String? currentImageUrl,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ChooseVillaIconSheet(
        villaId: villaId,
        villaName: villaName,
        currentImageUrl: currentImageUrl,
      ),
    );
  }
}

class _VillaDeletionSection extends ConsumerWidget {
  final String villaId;
  final String villaName;
  final String? imageUrl;
  final bool isOwner;
  final dynamic deletionRequest;

  const _VillaDeletionSection({
    required this.villaId,
    required this.villaName,
    required this.imageUrl,
    required this.isOwner,
    required this.deletionRequest,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final coral = isDark ? const Color(0xFFF28B8B) : const Color(0xFFC93D3D);
    final membersAsync = ref.watch(villaMembersProvider);
    final memberCount = membersAsync.maybeWhen(
      data: (list) => list.length,
      orElse: () => 0,
    );

    final req = deletionRequest;
    String subtitle = "Check balances and member approvals";
    if (req != null) {
      final approvals = req.approvals;
      final allApproved = membersAsync.maybeWhen(
        data: (list) =>
            list.isNotEmpty && list.every((m) => approvals.contains(m.user.id)),
        orElse: () => false,
      );
      if (allApproved) {
        subtitle = isOwner
            ? "All $memberCount members approved • Ready to delete"
            : "All $memberCount members approved • Waiting for owner";
      } else {
        subtitle = memberCount > 0
            ? "Approval pending • ${approvals.length} of $memberCount approved"
            : "Approval pending • ${approvals.length} approved";
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Villa management",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: coral.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.delete_outline_rounded,
                color: coral,
                size: 21,
              ),
            ),
            title: Text(
              "Delete villa",
              style: TextStyle(
                color: coral,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              showGlassyWaveSheet<void>(
                context: context,
                builder: (_) => _VillaDeletionSheet(
                  villaId: villaId,
                  fallbackVillaName: villaName,
                  fallbackImageUrl: imageUrl,
                  isOwner: isOwner,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _VillaDeletionSheet extends ConsumerStatefulWidget {
  final String villaId;
  final String fallbackVillaName;
  final String? fallbackImageUrl;
  final bool isOwner;

  const _VillaDeletionSheet({
    required this.villaId,
    required this.fallbackVillaName,
    required this.fallbackImageUrl,
    required this.isOwner,
  });

  @override
  ConsumerState<_VillaDeletionSheet> createState() =>
      _VillaDeletionSheetState();
}

class _VillaDeletionSheetState extends ConsumerState<_VillaDeletionSheet> {
  bool _isBusy = false;
  bool _serverReportedUnsettled = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.invalidate(villaBalanceProvider(widget.villaId));
      }
    });
  }

  Future<void> _requestDeletion() async {
    if (_isBusy) return;
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      final deleted =
          await ref.read(villaActionProvider).requestVillaDeletion();
      if (!mounted) return;
      if (deleted) {
        navigator.pop();
        router.go('/dashboard');
      } else {
        setState(() => _isBusy = false);
        messenger.showSnackBar(
          const SnackBar(
            content: Text("Deletion request sent to all members."),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '').trim();
      final lower = msg.toLowerCase();
      setState(() {
        _isBusy = false;
        if (lower.contains('balance') ||
            lower.contains('settl') ||
            lower.contains('owe') ||
            lower.contains('0')) {
          _serverReportedUnsettled = true;
          _errorText = null;
        } else {
          _errorText = msg.isEmpty ? 'Failed to request deletion.' : msg;
        }
      });
    }
  }

  Future<void> _respond(String action) async {
    if (_isBusy) return;
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      final deleted =
          await ref.read(villaActionProvider).respondVillaDeletion(action);
      if (!mounted) return;
      if (deleted) {
        navigator.pop();
        router.go('/dashboard');
        return;
      }
      if (action == 'reject') {
        navigator.pop();
      } else {
        setState(() => _isBusy = false);
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            action == 'approve'
                ? "Deletion approved."
                : "Deletion request rejected.",
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _errorText = e.toString().replaceFirst('Exception: ', '').trim();
      });
    }
  }

  Future<void> _confirmFinalDelete() async {
    if (_isBusy) return;
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);

    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      await ref.read(villaActionProvider).confirmVillaDeletion();
      if (!mounted) return;
      navigator.pop();
      router.go('/dashboard');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _errorText = e.toString().replaceFirst('Exception: ', '').trim();
      });
    }
  }

  Future<void> _cancel() async {
    if (_isBusy) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      await ref.read(villaActionProvider).cancelVillaDeletion();
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text("Deletion request cancelled.")),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _errorText = e.toString().replaceFirst('Exception: ', '').trim();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeVilla = ref.watch(activeVillaProvider);
    final userVillasAsync = ref.watch(userVillasProvider);
    final latestVillas = userVillasAsync.asData?.value;
    final matched = (latestVillas != null)
        ? latestVillas.where((uv) => uv.villa.id == widget.villaId).firstOrNull
        : null;
    final villa = matched?.villa ?? activeVilla?.villa;
    final villaName = villa?.name ?? widget.fallbackVillaName;
    final imageUrl = villa?.imageUrl ?? widget.fallbackImageUrl;
    final req = villa?.deletionRequest;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final amber = isDark ? const Color(0xFFF5A524) : const Color(0xFFD9820B);
    final green = isDark ? const Color(0xFF39C48D) : const Color(0xFF2E9E6B);
    final coral = isDark ? const Color(0xFFF28B8B) : const Color(0xFFC93D3D);

    final membersAsync = ref.watch(villaMembersProvider);
    final members = membersAsync.asData?.value ?? const [];
    final memberCount = members.length;
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    final hero = VillaArtwork(
      villaId: widget.villaId,
      imageUrl: imageUrl,
      size: 94,
    );

    Widget wrapError(Widget card) {
      if (_errorText == null || _errorText!.isEmpty) return card;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          card,
          const SizedBox(height: 10),
          Text(
            _errorText!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: coral,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    // ---------------------------------------------------------
    // 1) Active deletion request exists -> Pending OR Final Delete
    // ---------------------------------------------------------
    if (req != null) {
      final approvals = req.approvals;
      final hasApproved = approvals.contains(currentUid);
      final pendingMembers =
          members.where((m) => !approvals.contains(m.user.id)).toList();
      final allApproved = members.isNotEmpty && pendingMembers.isEmpty;

      final approvalDetail = memberCount > 0
          ? "${approvals.length} of $memberCount members approved"
          : "${approvals.length} approved";

      if (allApproved && widget.isOwner) {
        final memberPhrase = memberCount == 2
            ? "both members"
            : "all $memberCount members";
        return GlassyWaveSheet(
          tone: GlassySheetTone.coral,
          hero: hero,
          badgeIcon: Icons.delete_outline_rounded,
          title: "Delete $villaName?",
          subtitle:
              "This permanently deletes the villa for $memberPhrase. You can't undo this.",
          isBusy: _isBusy,
          body: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              wrapError(
                GlassySheetCard(
                  tone: GlassySheetTone.coral,
                  children: [
                    GlassyStatusRow(
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: green,
                      title: "All balances settled",
                      detail: "Every balance is ₹0.",
                    ),
                    GlassyStatusRow(
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: green,
                      title: "All members approved",
                      detail: approvalDetail,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: isDark
                      ? const Color(0xFF9EB0BD)
                      : const Color(0xFF5D707D),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: _isBusy ? null : _cancel,
                child: const Text(
                  "Withdraw deletion request",
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
          primaryLabel: "Delete villa",
          onPrimaryPressed: _confirmFinalDelete,
          secondaryLabel: "Keep villa",
        );
      }

      final pendingTitle = pendingMembers.length == 1
          ? "Waiting for ${pendingMembers.first.user.name}"
          : pendingMembers.length == 2
              ? "Waiting for ${pendingMembers[0].user.name} and ${pendingMembers[1].user.name}"
              : pendingMembers.isNotEmpty
                  ? "Waiting for ${pendingMembers.first.user.name} and ${pendingMembers.length - 1} others"
                  : allApproved
                      ? "Waiting for owner confirmation"
                      : "Waiting for approvals";

      return GlassyWaveSheet(
        tone: GlassySheetTone.mint,
        hero: hero,
        badgeIcon: Icons.schedule_rounded,
        title: allApproved ? "Ready to delete" : "Approval pending",
        subtitle: allApproved
            ? "All $memberCount members approved. Waiting for the owner to finish deleting $villaName."
            : "$villaName can be deleted once every active member approves.",
        isBusy: _isBusy,
        body: wrapError(
          GlassySheetCard(
            tone: GlassySheetTone.mint,
            children: [
              GlassyStatusRow(
                icon: Icons.check_circle_outline_rounded,
                iconColor: green,
                title: "All balances settled",
                detail: "Every balance is ₹0.",
              ),
              GlassyStatusRow(
                icon: allApproved
                    ? Icons.check_circle_outline_rounded
                    : Icons.schedule_rounded,
                iconColor: allApproved ? green : amber,
                title: allApproved ? "All members approved" : pendingTitle,
                detail: approvalDetail,
              ),
            ],
          ),
        ),
        primaryLabel: !hasApproved ? "Approve deletion" : "Done",
        onPrimaryPressed: !hasApproved
            ? () => _respond('approve')
            : () => Navigator.of(context).pop(),
        secondaryLabel: widget.isOwner ? "Cancel request" : "Reject",
        onSecondaryPressed:
            widget.isOwner ? _cancel : () => _respond('reject'),
      );
    }

    // ---------------------------------------------------------
    // 2) No active deletion request yet -> Live balance check
    // ---------------------------------------------------------
    final balanceAsync = ref.watch(villaBalanceProvider(widget.villaId));

    if (balanceAsync.isLoading && !balanceAsync.hasValue) {
      return GlassyWaveSheet(
        tone: GlassySheetTone.mint,
        hero: hero,
        badgeIcon: Icons.schedule_rounded,
        title: "Checking balances",
        subtitle:
            "Verifying that balances in $villaName are settled before deletion.",
        body: GlassySheetCard(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Row(
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    "Checking villa balances...",
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white : const Color(0xFF111A21),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        secondaryLabel: "Cancel",
      );
    }

    if (balanceAsync.hasError && !balanceAsync.hasValue) {
      return GlassyWaveSheet(
        tone: GlassySheetTone.mint,
        hero: hero,
        badgeIcon: Icons.error_outline_rounded,
        title: "Couldn't check balances",
        subtitle:
            "We couldn't verify whether all balances in $villaName are settled right now.",
        body: GlassySheetCard(
          children: [
            GlassyStatusRow(
              icon: Icons.wifi_off_rounded,
              iconColor: amber,
              title: "Balance verification required",
              detail: "Retry once your connection is back.",
            ),
          ],
        ),
        primaryLabel: "Retry check",
        onPrimaryPressed: () {
          ref.invalidate(villaBalanceProvider(widget.villaId));
        },
        secondaryLabel: "Cancel",
      );
    }

    final summary = balanceAsync.value!;
    final hasUnsettled = _serverReportedUnsettled ||
        summary.peopleWhoOweMe.any((p) => p.owesMe >= 0.01) ||
        summary.peopleIOwe.any((p) => p.iOwe >= 0.01);

    if (hasUnsettled) {
      return GlassyWaveSheet(
        tone: GlassySheetTone.mint,
        hero: hero,
        badgeIcon: Icons.fact_check_outlined,
        title: "Before you delete",
        subtitle:
            "$villaName needs settled balances and approval from every active member.",
        body: GlassySheetCard(
          children: [
            GlassyStatusRow(
              icon: Icons.error_outline_rounded,
              iconColor: amber,
              title: "Balances outstanding",
              detail: "Settle all balances to ₹0.",
            ),
            GlassyStatusRow(
              icon: Icons.schedule_rounded,
              iconColor: amber,
              title: "Approvals required",
              detail: "Every active member must approve.",
            ),
          ],
        ),
        primaryLabel: "View balances",
        onPrimaryPressed: () {
          Navigator.of(context).pop();
          ref.read(villaNavigationProvider.notifier).setIndex(0);
        },
        secondaryLabel: "Cancel",
      );
    }

    // Sole member with settled balances -> server deletes immediately upon request
    final isSoleMember = membersAsync.hasValue && memberCount <= 1;
    if (isSoleMember) {
      return GlassyWaveSheet(
        tone: GlassySheetTone.coral,
        hero: hero,
        badgeIcon: Icons.delete_outline_rounded,
        title: "Delete $villaName?",
        subtitle:
            "You're the only member in $villaName. Deleting removes it permanently and can't be undone.",
        isBusy: _isBusy,
        body: wrapError(
          GlassySheetCard(
            tone: GlassySheetTone.coral,
            children: [
              GlassyStatusRow(
                icon: Icons.check_circle_outline_rounded,
                iconColor: green,
                title: "All balances settled",
                detail: "Every balance is ₹0.",
              ),
            ],
          ),
        ),
        primaryLabel: "Delete villa",
        onPrimaryPressed: _requestDeletion,
        secondaryLabel: "Keep villa",
      );
    }

    // Owner with settled balances & multiple members -> initiate approval workflow
    return GlassyWaveSheet(
      tone: GlassySheetTone.mint,
      hero: hero,
      badgeIcon: Icons.fact_check_outlined,
      title: "Request villa deletion",
      subtitle:
          "$villaName needs settled balances and approval from every active member.",
      isBusy: _isBusy,
      body: wrapError(
        GlassySheetCard(
          children: [
            GlassyStatusRow(
              icon: Icons.check_circle_outline_rounded,
              iconColor: green,
              title: "Your balances settled",
              detail: "Your balance in $villaName is ₹0.",
            ),
            GlassyStatusRow(
              icon: Icons.schedule_rounded,
              iconColor: amber,
              title: "Approvals required",
              detail: memberCount > 0
                  ? "All $memberCount active members must approve."
                  : "Every active member must approve.",
            ),
          ],
        ),
      ),
      primaryLabel: "Request deletion",
      onPrimaryPressed: _requestDeletion,
      secondaryLabel: "Cancel",
    );
  }
}


// =============================================================
// VILLA INFORMATION CARD
// =============================================================

class _VillaInformationCard extends StatelessWidget {

  final String villaName;
  final String villaId;
  final String? imageUrl;
  final String roleLabel;
  final int? memberCount;
  final bool isOwner;
  final VoidCallback? onChangeIconTap;
  final VoidCallback? onChangeNameTap;

  const _VillaInformationCard({
    required this.villaName,
    required this.villaId,
    required this.imageUrl,
    required this.roleLabel,
    required this.memberCount,
    required this.isOwner,
    this.onChangeIconTap,
    this.onChangeNameTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: onChangeIconTap,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          VillaArtwork(
                            villaId: villaId,
                            imageUrl: imageUrl,
                            size: 86,
                          ),
                          if (onChangeIconTap != null)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: scheme.primary,
                                  border: Border.all(
                                    color: Theme.of(context).cardTheme.color ??
                                        scheme.surface,
                                    width: 2,
                                  ),
                                ),
                                child: Icon(
                                  Icons.edit_rounded,
                                  size: 14,
                                  color: scheme.onPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  villaName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primary.withValues(
                                    alpha: isDark ? 0.16 : 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  roleLabel,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                    color: scheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            memberCount != null
                                ? "$memberCount ${memberCount == 1 ? 'member' : 'members'}"
                                : "Your active villa",
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (onChangeIconTap != null) ...[
                            const SizedBox(height: 10),
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: onChangeIconTap,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primary.withValues(
                                    alpha: isDark ? 0.14 : 0.10,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: scheme.primary.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.photo_library_outlined,
                                      size: 15,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      "Change icon",
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                if (villaId.isNotEmpty) ...[

                  const SizedBox(height: 16),

                  const Divider(
                    height: 1,
                  ),

                  const SizedBox(height: 14),

                  Row(
                    children: [

                      const Icon(
                        Icons.tag_outlined,
                        size: 18,
                      ),

                      const SizedBox(width: 10),

                      const Text(
                        "Villa ID",
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const Spacer(),

                      Text(
                        villaId.length > 6
                            ? "${villaId.substring(0, 6)}..."
                            : villaId,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          if (isOwner && onChangeNameTap != null) ...[
            const Divider(
              height: 1,
            ),
            ListTile(
              leading: Icon(
                Icons.edit_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text(
                "Change villa name",
              ),
              subtitle: const Text(
                "Update the name of this villa",
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios,
                size: 16,
              ),
              onTap: onChangeNameTap,
            ),
          ],
        ],
      ),
    );
  }
}

// =============================================================
// RENAME VILLA GLASSY SHEET
// =============================================================

class _RenameVillaSheet extends ConsumerStatefulWidget {
  final String villaId;
  final String currentName;
  final String? imageUrl;

  const _RenameVillaSheet({
    required this.villaId,
    required this.currentName,
    required this.imageUrl,
  });

  @override
  ConsumerState<_RenameVillaSheet> createState() => _RenameVillaSheetState();
}

class _RenameVillaSheetState extends ConsumerState<_RenameVillaSheet> {
  late final TextEditingController _nameController;
  bool _saving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.currentName,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool get _canSave {
    final trimmed = _nameController.text.trim();
    return !_saving &&
        trimmed.isNotEmpty &&
        trimmed != widget.currentName.trim();
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final trimmed = _nameController.text.trim();

    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      await ref.read(villaActionProvider).updateVillaName(
        newName: trimmed,
      );

      if (!mounted) return;
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Villa name updated."),
        ),
      );
    } catch (e, stack) {
      AppLogger.error(
        "Update villa name failed in UI",
        e,
        stack,
      );
      if (!mounted) return;
      final rawMessage = e
          .toString()
          .replaceFirst('Exception: ', '')
          .trim();
      setState(() {
        _saving = false;
        _errorText = rawMessage.isEmpty
            ? "Unable to update villa name. Please try again."
            : rawMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = GlassySheetPalette.of(context, GlassySheetTone.mint);

    return GlassyWaveSheet(
      tone: GlassySheetTone.mint,
      hero: VillaArtwork(
        villaId: widget.villaId,
        imageUrl: widget.imageUrl,
        size: 94,
      ),
      badgeIcon: Icons.edit_rounded,
      title: "Rename villa",
      subtitle: "Everyone in ${widget.currentName} will see the new name.",
      isBusy: _saving,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _nameController,
            autofocus: true,
            enabled: !_saving,
            maxLength: 50,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) {
              setState(() {
                _errorText = null;
              });
            },
            onSubmitted: (_) => _save(),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: palette.title,
            ),
            decoration: InputDecoration(
              labelText: "Villa name",
              counterText: "",
              filled: true,
              fillColor: palette.cardSurface,
              labelStyle: TextStyle(
                color: palette.accent,
                fontWeight: FontWeight.w600,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: palette.cardBorder,
                  width: 1.2,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: palette.accent,
                  width: 1.8,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              suffixIcon: _nameController.text.isNotEmpty && !_saving
                  ? IconButton(
                      tooltip: "Clear name",
                      onPressed: () {
                        _nameController.clear();
                        setState(() {
                          _errorText = null;
                        });
                      },
                      icon: Icon(
                        Icons.cancel_outlined,
                        size: 20,
                        color: isDark
                            ? const Color(0xFF8FA1AE)
                            : const Color(0xFF6B7D89),
                      ),
                    )
                  : null,
            ),
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                _errorText!,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? const Color(0xFFF28B8B)
                      : const Color(0xFFC93D3D),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
      primaryLabel: "Save name",
      onPrimaryPressed: _canSave ? _save : null,
      secondaryLabel: "Cancel",
    );
  }
}

// =============================================================
// CHOOSE VILLA ICON BOTTOM SHEET
// =============================================================

class _ChooseVillaIconSheet extends ConsumerStatefulWidget {
  final String villaId;
  final String villaName;
  final String? currentImageUrl;

  const _ChooseVillaIconSheet({
    required this.villaId,
    required this.villaName,
    required this.currentImageUrl,
  });

  @override
  ConsumerState<_ChooseVillaIconSheet> createState() =>
      _ChooseVillaIconSheetState();
}

class _ChooseVillaIconSheetState
    extends ConsumerState<_ChooseVillaIconSheet> {
  late int _currentIndex;
  late int _selectedIndex;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = resolveVillaStyleIndex(
      widget.villaId,
      imageUrl: widget.currentImageUrl,
    );
    _selectedIndex = _currentIndex;
  }

  Future<void> _saveIcon() async {
    if (_saving) return;
    final chosen = kVillaIcons[_selectedIndex];
    setState(() => _saving = true);

    try {
      await ref
          .read(villaActionProvider)
          .updateVillaIcon(imageUrl: chosen.imageUrlValue);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Villa icon updated to "${chosen.label}"'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to update villa icon: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF18212A) : Colors.white;
    final tileBg = isDark ? const Color(0xFF202B36) : const Color(0xFFF6F9FC);
    final borderColor = isDark ? const Color(0x1AFFFFFF) : scheme.outline;
    final currentBadgeBg =
        isDark ? const Color(0xFF111820) : const Color(0xFFE2E8F0);

    return Center(
      heightFactor: 1.0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Choose villa icon",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Everyone in ${widget.villaName} will see this icon.",
                            style: TextStyle(
                              fontSize: 13.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: IconButton(
                        tooltip: "Close",
                        style: IconButton.styleFrom(
                          backgroundColor: scheme.surfaceContainerHighest,
                        ),
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.0,
                  ),
                  itemCount: kVillaIcons.length,
                  itemBuilder: (context, index) {
                    final iconSpec = kVillaIcons[index];
                    final isCurrent = index == _currentIndex;
                    final isSelected = index == _selectedIndex;

                    return InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _saving
                          ? null
                          : () => setState(() => _selectedIndex = index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? scheme.primary.withValues(
                                  alpha: isDark ? 0.14 : 0.08,
                                )
                              : tileBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected ? scheme.primary : borderColor,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Stack(
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Center(
                                    child: Image.asset(
                                      iconSpec.assetPath,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  iconSpec.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: isSelected
                                        ? scheme.primary
                                        : scheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            if (isCurrent)
                              Positioned(
                                top: 0,
                                left: 0,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: currentBadgeBg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    "Current",
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                            if (isSelected)
                              Positioned(
                                top: 0,
                                right: 0,
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: scheme.primary,
                                  ),
                                  child: Icon(
                                    Icons.check_rounded,
                                    size: 15,
                                    color: scheme.onPrimary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: const StadiumBorder(),
                      backgroundColor: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                    ),
                    icon: _saving
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: scheme.onPrimary,
                            ),
                          )
                        : const Icon(Icons.check_rounded),
                    label: Text(
                      _saving ? "Saving..." : "Save icon",
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: _saving ? null : _saveIcon,
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(120, 44),
                    ),
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: Text(
                      "Cancel",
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