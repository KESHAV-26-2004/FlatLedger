import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

import '../../../core/utils/app_logger.dart';
import '../../../models/role.dart';
import '../../../providers/active_villa_provider.dart';
import '../../../providers/invitation_action_provider.dart';
import '../../../providers/invitation_provider.dart';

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


    switch(selectedRole){

      case "Accountant":
        role = VillaRole.accountant;
        break;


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


    final invitations =
    villa == null
        ? null
        : ref.watch(
      villaInvitationsProvider(
        villa.villa.id,
      ),
    );

    return Scaffold(


      appBar:
      AppBar(

        title:
        const Text(
          "Invite Member",
        ),

      ),



      body:
      Padding(

        padding:
        const EdgeInsets.all(20),


        child:
        Column(


          crossAxisAlignment:
          CrossAxisAlignment.start,


          children:[



            const Text(

              "Create Invitation",

              style:
              TextStyle(

                fontSize:26,

                fontWeight:
                FontWeight.bold,

              ),

            ),

            const SizedBox(
              height:30,
            ),

            DropdownButtonFormField<String>(

              value:
              selectedRole,

              decoration:
              const InputDecoration(

                labelText:
                "Member Role",

              ),

              items:[

                "Member",
                "Accountant",
                "Viewer",

              ]
                  .map(
                      (e)=>DropdownMenuItem(

                    value:e,

                    child:
                    Text(e),

                  )
              )
                  .toList(),



              onChanged:(value){

                setState(() {

                  selectedRole =
                  value!;

                });

              },

            ),



            const SizedBox(
              height:20,
            ),




            DropdownButtonFormField<String>(


              value:
              selectedExpiry,


              decoration:
              const InputDecoration(

                labelText:
                "Expires After",

              ),



              items:[

                "24 Hours",
                "3 Days",
                "7 Days",

              ]
                  .map(
                      (e)=>DropdownMenuItem(

                    value:e,

                    child:
                    Text(e),

                  )
              )
                  .toList(),



              onChanged:(value){

                setState(() {

                  selectedExpiry =
                  value!;

                });

              },


            ),



            const SizedBox(
              height:40,
            ),



            SizedBox(

              width:
              double.infinity,


              child:
              ElevatedButton.icon(

                icon:
                const Icon(
                  Icons.link,
                ),


                label:
                const Text(
                  "Generate Invite",
                ),


                onPressed:
                creatingInvite
                    ? null
                    : createInvite,


              ),

            ),




            const SizedBox(
              height:30,
            ),



            if(invitations != null)

              invitations.when(

                loading:(){

                  return const Center(
                    child:
                    CircularProgressIndicator(),
                  );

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

                    children:list.map((invite){


                      return Card(

                        child:
                        Padding(

                          padding:
                          const EdgeInsets.all(20),


                          child:
                          Column(

                            children:[


                              const Text(
                                "Active Invitation",
                              ),



                              const SizedBox(
                                height:10,
                              ),



                              Text(

                                invite.token,

                                style:
                                const TextStyle(

                                  fontSize:32,

                                  fontWeight:
                                  FontWeight.bold,

                                  letterSpacing:4,

                                ),

                              ),



                              const SizedBox(
                                height:10,
                              ),



                              Text(

                                "Expires: ${invite.expiresAt}",

                              ),



                              const SizedBox(
                                height:15,
                              ),



                              Row(

                                mainAxisAlignment:
                                MainAxisAlignment.center,


                                children:[


                                  OutlinedButton.icon(

                                    icon:
                                    const Icon(
                                      Icons.copy,
                                    ),

                                    label:
                                    const Text(
                                      "Copy",
                                    ),

                                    onPressed:(){
                                      _copyInviteToken(
                                        invite.token,
                                      );
                                    },


                                  ),



                                  const SizedBox(
                                    width:10,
                                  ),



                                  ElevatedButton.icon(

                                    icon:
                                    const Icon(
                                      Icons.share,
                                    ),

                                    label:
                                    const Text(
                                      "Share (Soon)",
                                    ),

                                    onPressed:(){
                                      _showShareComingSoon();
                                    },


                                  ),


                                ],

                              )


                            ],

                          ),

                        ),

                      );


                    }).toList(),

                  );


                },

              )

          ],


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

  void _showShareComingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "Share will be available soon.",
        ),
      ),
    );
  }


}