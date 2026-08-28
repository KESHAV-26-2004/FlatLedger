import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';


import '../models/membership_model.dart';
import '../services/membership_service.dart';
import '../repositories/membership_repository.dart';



final membershipServiceProvider =
Provider<MembershipService>((ref){

  return MembershipService();

});




final membershipRepositoryProvider =
Provider<MembershipRepository>((ref){

  return MembershipRepository(
    ref.read(membershipServiceProvider),
  );

});

final userMembershipProvider =
StreamProvider.family<List<MembershipModel>, String>(
        (ref, userId) {

      return ref
          .read(membershipRepositoryProvider)
          .watchUserMemberships(
        userId,
      );
    });