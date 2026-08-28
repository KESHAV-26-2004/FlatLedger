import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/villa_model.dart';
import '../models/membership_model.dart';
import '../models/role.dart';

import 'villa_provider.dart';
import 'membership_provider.dart';


final villaActionProvider =
Provider<VillaActionController>((ref){

  return VillaActionController(
    ref,
  );

});



class VillaActionController {


  final Ref ref;


  VillaActionController(
      this.ref,
      );



  Future<void> createVilla({

    required String name,

    required String address,

    required String userId,

  }) async {


    final now =
    DateTime.now();



    final tempVilla =
    VillaModel(

      id:'',

      name:name,

      address:address,

      ownerId:userId,

      createdAt:now,

      updatedAt:now,

    );



    final villaId =
    await ref
        .read(villaRepositoryProvider)
        .createVilla(
      tempVilla,
    );



    final membership =
    MembershipModel(

      id:'',

      userId:userId,

      villaId:villaId,

      role:VillaRole.owner,

      joinedAt:now,

    );



    await ref
        .read(membershipRepositoryProvider)
        .createMembership(
      membership,
    );


  }


}