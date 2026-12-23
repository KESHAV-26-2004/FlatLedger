import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/role_permissions.dart';
import '../../../core/widgets/glassy_wave_sheet.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../models/permission.dart';
import '../../../models/role.dart';
import '../../../providers/active_villa_provider.dart';
import '../../../providers/app_config_provider.dart';
import '../../../providers/invitation_action_provider.dart';
import '../../../providers/invitation_provider.dart';
import '../../../providers/villa_members_provider.dart';
import 'widgets/invite_ticket_card.dart';

import 'package:flutter/material.dart';


class InviteMemberScreen extends ConsumerStatefulWidget{

  const InviteMemberScreen({
    super.key,
  });


  @override
  ConsumerState<InviteMemberScreen> createState() =>
      _InviteMemberScreenState();

}



class _InviteMemberScreenState
    extends ConsumerState<InviteMemberScreen> {

  String selectedRole = "Member";


  String selectedExpiry = "24 Hours";
  bool creatingInvite = false;


  Future<void> createInvite() async {
    if (creatingInvite) {
      return;
    }


    final villa =
    ref.read(activeVillaProvider);



    final user =
        FirebaseAuth.instance.currentUser;



    if(villa == null || user == null){
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Please log in again.",
          ),
        ),
      );
      return;

    }



    VillaRole role;


    switch (selectedRole) {
      case "Viewer":
        role = VillaRole.viewer;
        break;

      default:
        role = VillaRole.member;
    }




    DateTime expiry;


    switch(selectedExpiry){

      case "24 Hours":

        expiry =
            DateTime.now()
                .add(
              const Duration(hours:24),
            );

        break;


      case "3 Days":

        expiry =
            DateTime.now()
                .add(
              const Duration(days:3),
            );

        break;


      default:

        expiry =
            DateTime.now()
                .add(
              const Duration(days:7),
            );

    }




    setState(() {
      creatingInvite = true;
    });

    try {
      await ref
          .read(invitationActionProvider)
          .createInvitation(

        villaId:
        villa.villa.id,


        userId:
        user.uid,


        role:
        role,


        expiresAt:
        expiry,

      );

      ref.invalidate(
        villaInvitationsProvider(
          villa.villa.id,
        ),
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Invitation created.",
          ),
        ),
      );

    }
    catch(e, stack){
      AppLogger.error(
        "Create invitation failed in UI",
        e,
        stack,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(

        const SnackBar(
          content:
          Text(
            "Unable to create invitation. Please try again.",
          ),
        ),

      );
    } finally {
      if (mounted) {
        setState(() {
          creatingInvite = false;
        });
      }
    }


  }


  @override
  Widget build(BuildContext context) {

    final villa =
    ref.watch(activeVillaProvider);

    final isReadOnly =
        ref.watch(appConfigProvider).asData?.value?.readOnlyMode == true;

    final canCreateInvite = villa != null &&
        RolePermissions.hasPermission(villa.role, Permission.createInvitation);
    final canRevokeInvite = villa != null &&
        RolePermissions.hasPermission(villa.role, Permission.revokeInvitation);


    final invitations =
    villa == null
        ? null
        : ref.watch(
      villaInvitationsProvider(
        villa.villa.id,
      ),
    );
    final members = ref.watch(villaMembersProvider).asData?.value ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(villa?.villa.name ?? "Villa"),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            if (villa == null) return;
            ref.invalidate(villaInvitationsProvider(villa.villa.id));
            await ref.read(villaInvitationsProvider(villa.villa.id).future);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Invite Member",
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: _InviteAvatarCluster(members: members),
                ),
                const SizedBox(height: 20),
                if (canCreateInvite) ...[
                const Text(
                  "Choose a role",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      _RoleRadioRow(
                        icon: Icons.group_add_outlined,
                        title: "Member",
                        subtitle: "Can add and split expenses",
                        selected: selectedRole == "Member",
                        onTap: () => setState(() => selectedRole = "Member"),
                      ),
                      const Divider(height: 1, indent: 56),
                      _RoleRadioRow(
                        icon: Icons.visibility_outlined,
                        title: "Viewer",
                        subtitle: "Can only view the villa",
                        selected: selectedRole == "Viewer",
                        onTap: () => setState(() => selectedRole = "Viewer"),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 20,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          "Expires after",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedExpiry,
                            borderRadius: BorderRadius.circular(16),
                            icon: const Icon(Icons.keyboard_arrow_down_rounded),
                            items: const ["24 Hours", "3 Days", "7 Days"]
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e,
                                    child: Text(
                                      e.toLowerCase(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() => selectedExpiry = value);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      shape: const StadiumBorder(),
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    ),
                    icon: const Icon(Icons.link),
                    label: Text(
                      creatingInvite ? "Generating..." : "Create invite",
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed:
                        (creatingInvite || isReadOnly) ? null : createInvite,
                  ),
                ),
                ] else ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.visibility_outlined,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Viewers can view active invite codes but cannot create or revoke them.",
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 22),



              if(invitations != null)

                invitations.when(

                  loading:(){

                    return const ShimmerListCard();

                  },


                  error:(e,_){
                    AppLogger.error(
                      "Failed to load invitations",
                      e,
                      null,
                    );

                    return const Text(
                      "Could not load invitations.",
                    );

                  },


                  data:(list){


                    if(list.isEmpty){

                      return const SizedBox();

                    }



                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: list.map((invite) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: InviteTicketCard(
                            invite: invite,
                            onCopy: () => _copyInviteToken(invite.token),
                            onShare: () => _shareInviteToken(
                              invite.token,
                              villa?.villa.name ?? "Villa",
                            ),
                            onRevoke: canRevokeInvite
                                ? () => _confirmRevokeInvite(
                                      villaId: invite.villaId,
                                      invitationId: invite.id,
                                      token: invite.token,
                                    )
                                : null,
                          ),
                        );
                      }).toList(),
                    );


                  },

                )

            ],


          ),


        ),
        ),
      ),


    );


  }

  Future<void> _copyInviteToken(
      String token,
      ) async {
    await Clipboard.setData(
      ClipboardData(
        text: token,
      ),
    );

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "Invitation code copied.",
        ),
      ),
    );
  }

  Future<void> _shareInviteToken(
    String token,
    String villaName,
  ) async {
    await SharePlus.instance.share(
      ShareParams(
        text:
            'Join "$villaName" on FlatLedger!\nInvite code: $token',
      ),
    );
  }

  Future<void> _confirmRevokeInvite({
    required String villaId,
    required String invitationId,
    required String token,
  }) async {
    final palette = GlassySheetPalette.of(context, GlassySheetTone.coral);
    final confirmed = await showGlassyWaveSheet<bool>(
      context: context,
      builder: (sheetContext) => GlassyWaveSheet(
        tone: GlassySheetTone.coral,
        hero: Image.asset(
          'assets/invite/villa_invite.webp',
          width: 94,
          height: 94,
          fit: BoxFit.contain,
        ),
        badgeIcon: Icons.block_rounded,
        title: 'Revoke invite code?',
        subtitleSpan: TextSpan(
          children: [
            const TextSpan(text: 'No one will be able to use\n'),
            TextSpan(
              text: token,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: palette.title,
              ),
            ),
            const TextSpan(text: ' to request access again.'),
          ],
        ),
        primaryLabel: 'Revoke code',
        onPrimaryPressed: () => Navigator.pop(sheetContext, true),
        secondaryLabel: 'Cancel',
        secondaryOutlined: true,
        onSecondaryPressed: () => Navigator.pop(sheetContext, false),
        onClosePressed: () => Navigator.pop(sheetContext, false),
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(invitationActionProvider).revokeInvitation(
            villaId: villaId,
            invitationId: invitationId,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invitation revoked.")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to revoke invite: $e")),
      );
    }
  }


}

class _InviteAvatarCluster extends StatelessWidget {
  final List members;

  const _InviteAvatarCluster({required this.members});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ringColor = isDark ? const Color(0xFF1F2B38) : Colors.white;
    final defaultUrls = ['preset:chill_panda', 'preset:night_owl', 'preset:astro_cat'];
    final defaultNames = ['Panda', 'Owl', 'Cat'];

    String photoAt(int i) {
      if (i < members.length && members[i].user.photoUrl != null) {
        return members[i].user.photoUrl as String;
      }
      return defaultUrls[i];
    }

    String nameAt(int i) {
      if (i < members.length) {
        return members[i].user.name as String;
      }
      return defaultNames[i];
    }

    Widget framed(int i, double radius, {bool isCenter = false}) {
      return Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ringColor,
          border: Border.all(
            color: ringColor,
            width: isCenter ? 4 : 3.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: isDark
                    ? (isCenter ? 0.56 : 0.42)
                    : (isCenter ? 0.18 : 0.12),
              ),
              blurRadius: isCenter ? 20 : 14,
              spreadRadius: isCenter ? 1 : 0,
              offset: Offset(0, isCenter ? 8 : 5),
            ),
            BoxShadow(
              color: Colors.black.withValues(
                alpha: isDark ? 0.25 : 0.06,
              ),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: UserAvatar(
          name: nameAt(i),
          photoUrl: photoAt(i),
          radius: radius,
        ),
      );
    }

    return SizedBox(
      width: 196,
      height: 102,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned(left: 6, child: framed(0, 31)),
          Positioned(right: 6, child: framed(2, 31)),
          framed(1, 42, isCenter: true),
        ],
      ),
    );
  }
}

class _RoleRadioRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _RoleRadioRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: selected ? scheme.primary : scheme.onSurfaceVariant),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
      ),
      trailing: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? scheme.primary : scheme.outline,
            width: 2,
          ),
        ),
        padding: const EdgeInsets.all(4),
        child: selected
            ? DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary,
                ),
              )
            : null,
      ),
    );
  }
}