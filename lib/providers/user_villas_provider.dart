import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_villa_model.dart';
import 'membership_provider.dart';
import 'villa_provider.dart';



final userVillasProvider =
FutureProvider<List<UserVillaModel>>((ref) async {


  final user =
      FirebaseAuth.instance.currentUser;


  if(user == null){

    return [];

  }


  final memberships =
  await ref.watch(
      userMembershipProvider(
        user.uid,
      ).future
  );



  final villaRepository =
  ref.read(
      villaRepositoryProvider
  );



  final List<UserVillaModel> villas = [];



  for(final membership in memberships){


    final villa =
    await villaRepository.getVillaById(
      membership.villaId,
    );



    if(villa != null){


      villas.add(

        UserVillaModel(

          villa:villa,

          role:membership.role,

        ),

      );


    }


  }



  return villas;


});