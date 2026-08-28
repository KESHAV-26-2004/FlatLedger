import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/join_request_model.dart';
import '../models/invitation_model.dart';
import 'invitation_provider.dart';
import 'join_request_provider.dart';
import 'membership_provider.dart';

final joinActionProvider =
Provider<JoinActionController>((ref){

  return JoinActionController(ref);

});




class JoinActionController {


  final Ref ref;


  JoinActionController(this.ref);



  Future<void> joinVilla(
      String token,
      ) async {

    // ---------------------------------------------------------
    // 1. Get invitation
    // ---------------------------------------------------------

    final invitation =
    await ref
        .read(invitationRepositoryProvider)
        .getInvitationByToken(
      token,
    );

    if (invitation == null) {

      throw Exception(
        "Invalid invitation code",
      );

    }

    if (invitation.status !=
        InvitationStatus.pending) {

      throw Exception(
        "Invitation is no longer active",
      );

    }

    if (DateTime.now()
        .isAfter(invitation.expiresAt)) {

      throw Exception(
        "Invitation expired",
      );

    }

    if (invitation.usedCount >=
        invitation.maxUses) {

      throw Exception(
        "Invitation already used",
      );

    }

    // ---------------------------------------------------------
    // 2. Current user
    // ---------------------------------------------------------

    final user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {

      throw Exception(
        "User not logged in",
      );

    }

    final userId = user.uid;

    final villaId =
        invitation.villaId;


    // ---------------------------------------------------------
    // 3. CHECK ACTIVE MEMBERSHIP
    // ---------------------------------------------------------

    final existingMembership =
    await ref
        .read(membershipRepositoryProvider)
        .getMembership(
      villaId: villaId,
      userId: userId,
    );

    if (existingMembership != null) {

      throw Exception(
        "You are already a member of this villa",
      );

    }


    // ---------------------------------------------------------
    // 4. CHECK PENDING JOIN REQUEST
    // ---------------------------------------------------------

    final alreadyPending =
    await ref
        .read(joinRequestRepositoryProvider)
        .hasPendingJoinRequest(
      villaId: villaId,
      userId: userId,
    );

    if (alreadyPending) {

      throw Exception(
        "Your join request is already pending",
      );

    }


    // ---------------------------------------------------------
    // 5. Create join request
    // ---------------------------------------------------------

    final request =
    JoinRequestModel(

      id: '',

      invitationId:
      invitation.id,

      villaId:
      villaId,

      userId:
      userId,

      status:
      JoinRequestStatus.pending,

      createdAt:
      DateTime.now(),

    );


    await ref
        .read(joinRequestRepositoryProvider)
        .createJoinRequest(
      request,
    );

  }


}