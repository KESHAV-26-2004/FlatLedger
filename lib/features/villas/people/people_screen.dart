import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../providers/villa_members_provider.dart';
import '../../../providers/villa_join_requests_provider.dart';
import '../../../providers/join_request_action_provider.dart';
import '../../../models/person_detail_args.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../models/role.dart';
import '../../../providers/membership_action_provider.dart';
import '../../../models/villa_member_model.dart';
import '../../../providers/join_request_user_provider.dart';

class PeopleScreen extends ConsumerWidget {

  const PeopleScreen({
    super.key,
  });



  @override
  Widget build(
      BuildContext context,
      WidgetRef ref,
      ) {


    final members =
    ref.watch(villaMembersProvider);

    final requests =
    ref.watch(villaJoinRequestsProvider);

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
        currentMember != null &&
            currentMember.membership.role == VillaRole.owner;

    return Scaffold(

      body:

      SafeArea(

        child:

        Padding(

          padding:
          const EdgeInsets.all(20),


          child:

          Column(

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

                width:
                double.infinity,


                child:
                ElevatedButton.icon(

                  icon:
                  const Icon(
                    Icons.person_add,
                  ),


                  label:
                  const Text(
                    "Invite Member",
                  ),


                  onPressed:(){

                    context.push('/invite-member');

                  },


                ),

              ),

              const SizedBox(
                height:25,
              ),

              const Text(
                "Pending Requests",
                style: TextStyle(
                  fontSize:20,
                  fontWeight:FontWeight.bold,
                ),
              ),

              const SizedBox(
                height:15,
              ),


              requests.when(

                  loading:()=>const CircularProgressIndicator(),


                  error:(e,_)=>
                      Text(e.toString()),


                  data:(list){


                    if(list.isEmpty){

                      return const Text(
                        "No pending requests",
                      );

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
                                  leading: CircleAvatar(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  title: Text(
                                    "Loading user...",
                                  ),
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

                                    leading: CircleAvatar(
                                      child: Text(
                                        userName.isNotEmpty
                                            ? userName[0].toUpperCase()
                                            : "?",
                                      ),
                                    ),

                                    title: Text(
                                      userName,
                                    ),

                                    subtitle: const Text(
                                      "Wants to join villa",
                                    ),

                                    trailing: canAcceptRequests
                                        ? Row(
                                      mainAxisSize:
                                      MainAxisSize.min,

                                      children: [

                                        IconButton(
                                          icon: const Icon(
                                            Icons.check,
                                          ),

                                          onPressed: () async {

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
                                            }
                                          },
                                        ),

                                        IconButton(
                                          icon: const Icon(
                                            Icons.close,
                                          ),

                                          onPressed: () async {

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
                                            }
                                          },
                                        ),
                                      ],
                                    )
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



              Expanded(

                child:

                members.when(

                  loading:(){

                    return const Center(

                      child:
                      CircularProgressIndicator(),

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

                    return ListView.builder(

                      itemCount:
                      list.length,


                      itemBuilder:
                          (context,index){


                            final member =
                            list[index];


                            final currentUserId =
                                FirebaseAuth.instance.currentUser?.uid;

                        return Card(

                          child:ListTile(

                            leading:

                            CircleAvatar(

                              child:

                              Text(
                                member.user.name[0]
                                    .toUpperCase(),
                              ),

                            ),


                            title:

                            Text(
                              member.user.name,
                            ),


                            subtitle:

                            Text(
                              member.membership.role.name
                                  .toUpperCase(),
                            ),


                            trailing: member.user.id == currentUserId
                                ? const Text(
                              "YOU",
                              style: TextStyle(
                                color: Colors.grey,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                                : canRemoveMembers &&
                                member.membership.role != VillaRole.owner
                                ? PopupMenuButton<String>(
                              onSelected: (value) async {
                                if (value != 'remove') {
                                  return;
                                }

                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (dialogContext) {
                                    return AlertDialog(
                                      title: const Text(
                                        "Remove member?",
                                      ),
                                      content: Text(
                                        "${member.user.name} will be removed from this villa.\n\n"
                                            "Their membership will be disabled, but their "
                                            "previous expenses, payments, and history will remain intact.",
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(
                                              dialogContext,
                                              false,
                                            );
                                          },
                                          child: const Text("Cancel"),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(
                                              dialogContext,
                                              true,
                                            );
                                          },
                                          child: const Text("Remove Member"),
                                        ),
                                      ],
                                    );
                                  },
                                );

                                if (confirmed != true) {
                                  return;
                                }

                                try {
                                  await ref
                                      .read(membershipActionProvider)
                                      .removeMember(
                                    membershipId:
                                    member.membership.id,
                                    villaId:
                                    member.membership.villaId,
                                  );

                                  if (!context.mounted) {
                                    return;
                                  }

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        "${member.user.name} removed from villa",
                                      ),
                                    ),
                                  );
                                } catch (e) {
                                  if (!context.mounted) {
                                    return;
                                  }

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        "Failed to remove member: $e",
                                      ),
                                    ),
                                  );
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem<String>(
                                  value: 'remove',
                                  child: Text(
                                    "Remove Member",
                                  ),
                                ),
                              ],
                            )
                                : const Icon(
                              Icons.arrow_forward_ios,
                              size: 16,
                            ),


                            onTap:(){

                              if(member.user.id == currentUserId){

                                return;

                              }


                              context.push(

                                '/person-detail',

                                extra:

                                PersonDetailArgs(

                                  userId:
                                  member.user.id,


                                  name:
                                  member.user.name,

                                ),

                              );


                            },


                          ),

                        );

                      },

                    );


                  },

                ),

              ),


            ],

          ),

        ),

      ),

    );


  }

}