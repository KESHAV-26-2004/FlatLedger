import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/user_villa_model.dart';
import '../../../../providers/villa_members_provider.dart';

class VillaHeader extends ConsumerWidget {

  final UserVillaModel userVilla;


  const VillaHeader({

    super.key,

    required this.userVilla,

  });



  @override
  Widget build(BuildContext context, WidgetRef ref,){
    final members = ref.watch(villaMembersProvider);

    return Row(

      mainAxisAlignment:
      MainAxisAlignment.spaceBetween,


      children:[


        Column(

          crossAxisAlignment:
          CrossAxisAlignment.start,


          children:[


            Text(

              userVilla.villa.name,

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

              members.when(

              loading: () =>
              "${userVilla.role.name.toUpperCase()} • Loading...",

              error: (_,__) =>
              userVilla.role.name.toUpperCase(),

              data: (list) =>
              "${list.length} members • ${userVilla.role.name.toUpperCase()}",

              ),

              style:
              TextStyle(

                color:
                Colors.grey.shade400,

              ),
            ),
          ],
        ),

        CircleAvatar(

          radius:25,

          child:
          Text(
            userVilla.role.name[0]
                .toUpperCase(),
          ),

        ),


      ],

    );

  }

}