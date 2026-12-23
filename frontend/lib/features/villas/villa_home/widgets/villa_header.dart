import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/user_avatar.dart';
import '../../../../models/user_villa_model.dart';
import '../../../../providers/current_user_provider.dart';

class VillaHeader extends ConsumerWidget {

  final UserVillaModel userVilla;


  const VillaHeader({

    super.key,

    required this.userVilla,

  });



  @override
  Widget build(BuildContext context, WidgetRef ref,){
    final currentUser = ref.watch(currentUserProvider);
    final profile = currentUser.asData?.value;
    final count = userVilla.memberCount;
    final roleLabel = userVilla.role.name.toUpperCase();
    final subtitleText = count != null
        ? "$count ${count == 1 ? 'member' : 'members'} • $roleLabel"
        : roleLabel;
    final rawName = (profile?.name ??
            FirebaseAuth.instance.currentUser?.displayName ??
            '')
        .trim();
    final firstName = rawName.isEmpty
        ? ''
        : rawName.split(RegExp(r'\s+')).first;
    final greeting = firstName.isEmpty ? 'Hi there' : 'Hi, $firstName';

    return Row(

      mainAxisAlignment:
      MainAxisAlignment.spaceBetween,


      children:[


        Expanded(
          child: Column(

            crossAxisAlignment:
            CrossAxisAlignment.start,


            children:[


              Text(

                greeting,

                maxLines: 1,

                overflow: TextOverflow.ellipsis,

                style:
                const TextStyle(

                  fontSize:26,

                  fontWeight:
                  FontWeight.bold,

                ),

              ),


              const SizedBox(
                height:6,
              ),


              Text(
                subtitleText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        UserAvatar(
          name: profile?.name ?? userVilla.role.name,
          photoUrl: profile?.photoUrl,
          radius: 25,
        ),


      ],

    );

  }

}