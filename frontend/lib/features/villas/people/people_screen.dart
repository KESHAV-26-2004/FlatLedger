import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/glassy_wave_sheet.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../providers/active_villa_provider.dart';
import '../../../providers/villa_members_provider.dart';
import '../../../providers/villa_join_requests_provider.dart';
import '../../../providers/join_request_action_provider.dart';
import '../../../models/person_detail_args.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../models/role.dart';
import '../../../providers/membership_action_provider.dart';
import '../../../models/villa_member_model.dart';
import '../../../providers/join_request_user_provider.dart';

class PeopleScreen extends ConsumerStatefulWidget {

  const PeopleScreen({
    super.key,
  });

  @override
  ConsumerState<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends ConsumerState<PeopleScreen> {
  final Set<String> _processingRequestIds = {};

  @override
  Widget build(BuildContext context) {

    final activeVilla = ref.watch(activeVillaProvider);
    final isOwner = activeVilla?.role == VillaRole.owner;

    final members =
    ref.watch(villaMembersProvider);

    final requests = isOwner
        ? ref.watch(villaJoinRequestsProvider)
        : const AsyncValue.data(<dynamic>[]);

    final currentUserId =
        FirebaseAuth.instance.currentUser?.uid;

    final memberList = members.maybeWhen(
      data: (list) => list,
      orElse: () => <VillaMemberModel>[],
    );

    VillaMemberModel? currentMember;

    for (final member in memberList) {
      if (member.user.id == currentUserId) {
        currentMember = member;
        break;
      }
    }

    final canAcceptRequests =
        (currentMember != null &&
            currentMember.membership.role == VillaRole.owner) ||
        activeVilla?.role == VillaRole.owner;

    final bottomClearance = 20 + MediaQuery.paddingOf(context).bottom;

    return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(villaMembersProvider);
            if (isOwner) {
              ref.invalidate(villaJoinRequestsProvider);
            }
            await ref.read(villaMembersProvider.future);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20, 20, 20, bottomClearance),
            child: Column(

            crossAxisAlignment:
            CrossAxisAlignment.start,


            children:[


              const Text(

                "People",

                style:
                TextStyle(

                  fontSize:30,

                  fontWeight:
                  FontWeight.bold,

                ),

              ),



              const SizedBox(
                height:20,
              ),



              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    shape: const StadiumBorder(),
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  ),
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text(
                    "Invite Member",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onPressed: () {
                    final villaId = activeVilla?.villa.id;
                    if (villaId == null) return;
                    context.push('/villas/$villaId/invite');
                  },
                ),
              ),

              const SizedBox(height: 22),

              if (canAcceptRequests &&
                  (requests.asData?.value.isNotEmpty == true ||
                      requests.hasError)) ...[
                const Text(
                  "Pending Requests",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                requests.when(
                  loading: () => const SizedBox.shrink(),
                  error: (e, _) => Text(e.toString()),
                  data: (list) {
                    if (list.isEmpty) {
                      return const SizedBox.shrink();
                    }


                    return Column(

                      children:list.map((request){

                        return Card(
                          child: Consumer(
                            builder: (context, ref, _) {

                              final user =
                              ref.watch(
                                joinRequestUserProvider(
                                  request.userId,
                                ),
                              );

                              return user.when(

                                loading: () => const ListTile(
                                  leading: ShimmerSkeleton.circle(size: 40),
                                  title: ShimmerSkeleton(width: 120, height: 14),
                                ),

                                error: (e, _) => ListTile(
                                  leading: const CircleAvatar(
                                    child: Icon(
                                      Icons.person,
                                    ),
                                  ),
                                  title: const Text(
                                    "Unknown user",
                                  ),
                                  subtitle: const Text(
                                    "Wants to join villa",
                                  ),
                                ),

                                data: (profile) {

                                  final userName =
                                      profile?.name ?? "Unknown user";

                                  return ListTile(

                                    leading: UserAvatar(
                                      name: userName,
                                      photoUrl: profile?.photoUrl,
                                      radius: 20,
                                    ),

                                    title: Text(
                                      userName,
                                    ),

                                    subtitle: const Text(
                                      "Wants to join villa",
                                    ),

                                    trailing: canAcceptRequests
                                        ? (_processingRequestIds.contains(request.id)
                                            ? const Padding(
                                                padding: EdgeInsets.only(right: 12),
                                                child: SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                  ),
                                                ),
                                              )
                                            : Row(
                                      mainAxisSize:
                                      MainAxisSize.min,

                                      children: [

                                        IconButton(
                                          icon: const Icon(
                                            Icons.check,
                                          ),

                                          onPressed: () async {
                                            setState(() {
                                              _processingRequestIds.add(request.id);
                                            });
                                            try {

                                              await ref
                                                  .read(
                                                joinRequestActionProvider,
                                              )
                                                  .acceptRequest(
                                                request,
                                              );

                                              if (!context.mounted) {
                                                return;
                                              }

                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    "Member accepted",
                                                  ),
                                                ),
                                              );

                                            } catch (e) {

                                              if (!context.mounted) {
                                                return;
                                              }

                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    "Failed to accept request: $e",
                                                  ),
                                                ),
                                              );
                                            } finally {
                                              if (mounted) {
                                                setState(() {
                                                  _processingRequestIds.remove(request.id);
                                                });
                                              }
                                            }
                                          },
                                        ),

                                        IconButton(
                                          icon: const Icon(
                                            Icons.close,
                                          ),

                                          onPressed: () async {
                                            setState(() {
                                              _processingRequestIds.add(request.id);
                                            });
                                            try {

                                              await ref
                                                  .read(
                                                joinRequestActionProvider,
                                              )
                                                  .rejectRequest(
                                                request,
                                              );

                                              if (!context.mounted) {
                                                return;
                                              }

                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    "Request rejected",
                                                  ),
                                                ),
                                              );

                                            } catch (e) {

                                              if (!context.mounted) {
                                                return;
                                              }

                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    "Failed to reject request: $e",
                                                  ),
                                                ),
                                              );
                                            } finally {
                                              if (mounted) {
                                                setState(() {
                                                  _processingRequestIds.remove(request.id);
                                                });
                                              }
                                            }
                                          },
                                        ),
                                      ],
                                    ))
                                        : null,
                                  );
                                },
                              );
                            },
                          ),
                        );


                      }).toList(),

                    );


                  }

              ),

              const SizedBox(
                height:25,
              ),
              ],

              const Text(

                "Members",

                style:
                TextStyle(

                  fontSize:20,

                  fontWeight:
                  FontWeight.bold,

                ),

              ),



              const SizedBox(
                height:15,
              ),



              members.when(

                  loading:(){

                    return const Column(
                      children: [
                        ShimmerListCard(),
                        SizedBox(height: 10),
                        ShimmerListCard(),
                        SizedBox(height: 10),
                        ShimmerListCard(),
                      ],
                    );

                  },


                  error:(e,_){

                    return Center(

                      child:
                      Text(
                        e.toString(),
                      ),

                    );

                  },


                  data:(list){


                    if(list.isEmpty){

                      return const Center(

                        child:
                        Text(
                          "No members",
                        ),

                      );

                    }

                    final canRemoveMembers =
                        currentMember != null &&
                            (
                                currentMember.membership.role ==
                                    VillaRole.owner ||
                                    currentMember.membership.role ==
                                        VillaRole.admin
                            );

                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (var index = 0; index < list.length; index++) ...[
                            Builder(
                              builder: (context) {
                                final member = list[index];
                                final currentUserId =
                                    FirebaseAuth.instance.currentUser?.uid;
                                final roleRaw = member.membership.role.name;
                                final roleLabel = roleRaw[0].toUpperCase() +
                                    roleRaw.substring(1);

                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 4,
                                  ),
                                  leading: UserAvatar(
                                    name: member.user.name,
                                    photoUrl: member.user.photoUrl,
                                    radius: 21,
                                  ),
                                  title: Text(
                                    member.user.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(roleLabel),
                                  trailing: member.user.id == currentUserId
                                      ? Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            "YOU",
                                            style: TextStyle(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        )
                                      : (canRemoveMembers || isOwner) &&
                                              member.membership.role !=
                                                  VillaRole.owner
                                          ? IconButton(
                                              tooltip: "Member actions",
                                              icon: const Icon(
                                                Icons.more_vert_rounded,
                                              ),
                                              onPressed: () {
                                                _showMemberActionsSheet(
                                                  context: context,
                                                  member: member,
                                                  villaName:
                                                      activeVilla?.villa.name ??
                                                          "Villa",
                                                  isOwner: isOwner,
                                                  canRemoveMembers:
                                                      canRemoveMembers,
                                                );
                                              },
                                            )
                                          : const Icon(
                                              Icons.chevron_right_rounded,
                                            ),
                                  onTap: () {
                                    if (member.user.id == currentUserId) {
                                      return;
                                    }

                                    final encodedName =
                                        Uri.encodeComponent(member.user.name);
                                    context.push(
                                      '/villas/${member.membership.villaId}/people/${member.user.id}?name=$encodedName',
                                      extra: PersonDetailArgs(
                                        userId: member.user.id,
                                        name: member.user.name,
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                            if (index < list.length - 1)
                              const Divider(height: 1, indent: 72),
                          ],
                        ],
                      ),
                    );


                  },

                ),


            ],

          ),

        ),

      );


  }

  void _showMemberActionsSheet({
    required BuildContext context,
    required VillaMemberModel member,
    required String villaName,
    required bool isOwner,
    required bool canRemoveMembers,
  }) {
    showGlassyWaveSheet<void>(
      context: context,
      builder: (_) => _MemberManagementSheet(
        member: member,
        villaName: villaName,
        isOwner: isOwner,
        canRemoveMembers: canRemoveMembers,
      ),
    );
  }
}

enum _MemberSheetMode { actions, changeRole, removeMember }

class _MemberManagementSheet extends ConsumerStatefulWidget {
  final VillaMemberModel member;
  final String villaName;
  final bool isOwner;
  final bool canRemoveMembers;

  const _MemberManagementSheet({
    required this.member,
    required this.villaName,
    required this.isOwner,
    required this.canRemoveMembers,
  });

  @override
  ConsumerState<_MemberManagementSheet> createState() =>
      _MemberManagementSheetState();
}

class _MemberManagementSheetState
    extends ConsumerState<_MemberManagementSheet> {
  _MemberSheetMode _mode = _MemberSheetMode.actions;
  late VillaRole _selectedRole;
  bool _isBusy = false;
  String? _errorText;

  static const _editableRoles = [
    VillaRole.admin,
    VillaRole.member,
    VillaRole.viewer,
  ];

  @override
  void initState() {
    super.initState();
    final current = widget.member.membership.role;
    _selectedRole =
        _editableRoles.contains(current) ? current : VillaRole.member;
  }

  String _roleTitle(VillaRole role) {
    final raw = role.name;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  String _roleDescription(VillaRole role) {
    switch (role) {
      case VillaRole.admin:
        return "Helps manage the villa";
      case VillaRole.member:
        return "Can add and split expenses";
      case VillaRole.viewer:
        return "Can only view the villa";
      case VillaRole.accountant:
        return "Manages villa finances";
      case VillaRole.owner:
        return "Full villa control";
    }
  }

  IconData _roleIcon(VillaRole role) {
    switch (role) {
      case VillaRole.admin:
        return Icons.verified_user_outlined;
      case VillaRole.member:
        return Icons.people_outline_rounded;
      case VillaRole.viewer:
        return Icons.visibility_outlined;
      case VillaRole.accountant:
        return Icons.calculate_outlined;
      case VillaRole.owner:
        return Icons.shield_outlined;
    }
  }

  Future<void> _saveRole() async {
    if (_isBusy || _selectedRole == widget.member.membership.role) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      await ref.read(membershipActionProvider).changeMemberRole(
            membershipId: widget.member.membership.id,
            villaId: widget.member.membership.villaId,
            role: _selectedRole.name,
          );
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            "${widget.member.user.name} is now ${_roleTitle(_selectedRole)}",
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

  Future<void> _removeMember() async {
    if (_isBusy) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      await ref.read(membershipActionProvider).removeMember(
            membershipId: widget.member.membership.id,
            villaId: widget.member.membership.villaId,
          );
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text("${widget.member.user.name} removed from villa"),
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final member = widget.member;
    final currentRoleLabel = _roleTitle(member.membership.role);

    final avatar = UserAvatar(
      name: member.user.name,
      photoUrl: member.user.photoUrl,
      radius: 37,
    );

    Widget buildSheet() {
      switch (_mode) {
        case _MemberSheetMode.actions:
          final coral =
              isDark ? const Color(0xFFF28B8B) : const Color(0xFFC93D3D);
          final mintPalette =
              GlassySheetPalette.of(context, GlassySheetTone.mint);
          return GlassyWaveSheet(
            key: const ValueKey('member-actions'),
            tone: GlassySheetTone.mint,
            hero: avatar,
            badgeIcon: Icons.person_outline_rounded,
            title: member.user.name,
            subtitle: "$currentRoleLabel · ${widget.villaName}",
            body: GlassySheetCard(
              children: [
                if (widget.isOwner)
                  InkWell(
                    onTap: () {
                      setState(() {
                        _errorText = null;
                        _mode = _MemberSheetMode.changeRole;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            size: 21,
                            color: mintPalette.title,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Change role",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: mintPalette.title,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: mintPalette.subtitle,
                          ),
                        ],
                      ),
                    ),
                  ),
                if (widget.canRemoveMembers)
                  InkWell(
                    onTap: () {
                      setState(() {
                        _errorText = null;
                        _mode = _MemberSheetMode.removeMember;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.person_remove_outlined,
                            size: 21,
                            color: coral,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Remove member",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: coral,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: coral.withValues(alpha: 0.72),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            secondaryLabel: "Cancel",
          );

        case _MemberSheetMode.changeRole:
          final palette =
              GlassySheetPalette.of(context, GlassySheetTone.mint);
          final canSave =
              !_isBusy && _selectedRole != member.membership.role;
          return GlassyWaveSheet(
            key: const ValueKey('member-change-role'),
            tone: GlassySheetTone.mint,
            hero: avatar,
            badgeIcon: Icons.verified_user_outlined,
            title: "Change role",
            subtitle:
                "${member.user.name} · Currently a ${member.membership.role.name}",
            isBusy: _isBusy,
            body: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassySheetCard(
                  children: [
                    for (final role in _editableRoles)
                      InkWell(
                        onTap: _isBusy
                            ? null
                            : () {
                                setState(() {
                                  _selectedRole = role;
                                  _errorText = null;
                                });
                              },
                        child: Container(
                          color: _selectedRole == role
                              ? palette.selectedCardTint
                              : Colors.transparent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 13,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _roleIcon(role),
                                size: 21,
                                color: _selectedRole == role
                                    ? palette.accent
                                    : palette.subtitle,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _roleTitle(role),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: palette.title,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      _roleDescription(role),
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: palette.subtitle,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              _GlassyRadioDot(
                                selected: _selectedRole == role,
                                activeColor: palette.accent,
                                inactiveColor: isDark
                                    ? Colors.white.withValues(alpha: 0.24)
                                    : const Color(0xFFBDCBD2),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                if (_errorText != null && _errorText!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    _errorText!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? const Color(0xFFF28B8B)
                          : const Color(0xFFC93D3D),
                    ),
                  ),
                ],
              ],
            ),
            primaryLabel: "Save role",
            onPrimaryPressed: canSave ? _saveRole : null,
            secondaryLabel: "Cancel",
          );

        case _MemberSheetMode.removeMember:
          final coral =
              isDark ? const Color(0xFFF28B8B) : const Color(0xFFC93D3D);
          final mintIcon =
              isDark ? const Color(0xFF4FD1C5) : const Color(0xFF4A606D);
          return GlassyWaveSheet(
            key: const ValueKey('member-remove'),
            tone: GlassySheetTone.coral,
            hero: avatar,
            badgeIcon: Icons.person_remove_outlined,
            title: "Remove ${member.user.name}?",
            subtitle:
                "${member.user.name} will lose access to ${widget.villaName}.",
            isBusy: _isBusy,
            body: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassySheetCard(
                  tone: GlassySheetTone.coral,
                  children: [
                    GlassyStatusRow(
                      icon: Icons.history_rounded,
                      iconColor: mintIcon,
                      title: "What stays in ${widget.villaName}",
                      detail:
                          "${member.user.name}'s past expenses, payments and activity will remain in the ledger.",
                    ),
                  ],
                ),
                if (_errorText != null && _errorText!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    _errorText!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: coral,
                    ),
                  ),
                ],
              ],
            ),
            primaryLabel: "Remove member",
            onPrimaryPressed: _removeMember,
            secondaryLabel: "Keep member",
          );
      }
    }

    return AnimatedSwitcher(
      duration:
          disableAnim ? Duration.zero : const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: buildSheet(),
    );
  }
}

class _GlassyRadioDot extends StatelessWidget {
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;

  const _GlassyRadioDot({
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? activeColor : inactiveColor,
          width: selected ? 2 : 1.6,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: activeColor,
                ),
              ),
            )
          : null,
    );
  }
}