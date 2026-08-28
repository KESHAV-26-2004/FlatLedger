import 'package:flatledger/providers/villa_join_requests_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/join_request_model.dart';
import '../models/membership_model.dart';
import '../models/role.dart';

import 'join_request_provider.dart';
import 'invitation_provider.dart';
import 'refresh_provider.dart';

final joinRequestActionProvider =
Provider<JoinRequestActionController>((ref) {
  return JoinRequestActionController(ref);
});

class JoinRequestActionController {

  final Ref ref;

  JoinRequestActionController(this.ref);

  Future<void> acceptRequest(
      JoinRequestModel request,
      ) async {

    final now = DateTime.now();

    final currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception(
        "User not logged in",
      );
    }

    // ---------------------------------------------------------
    // Get invitation
    // ---------------------------------------------------------

    final invitation =
    await ref
        .read(invitationRepositoryProvider)
        .getInvitationById(
      request.invitationId,
    );

    if (invitation == null) {
      throw Exception(
        "Invitation no longer exists",
      );
    }

    // ---------------------------------------------------------
    // Create membership
    // ---------------------------------------------------------

    final membership =
    MembershipModel(
      id: '',
      userId: request.userId,
      villaId: request.villaId,
      role: VillaRole.member,
      joinedAt: now,
    );

    // ---------------------------------------------------------
    // Accept request atomically
    // ---------------------------------------------------------

    await ref
        .read(joinRequestRepositoryProvider)
        .acceptJoinRequest(
      request: request,
      membership: membership,
      invitation: invitation,
      respondedBy: currentUser.uid,
      respondedAt: now,
    );

    // ---------------------------------------------------------
    // Refresh people / requests
    // ---------------------------------------------------------

    ref
        .read(appRefreshProvider)
        .afterMemberAccepted(
      villaId: request.villaId,
    );
  }


  Future<void> rejectRequest(
      JoinRequestModel request,
      ) async {

    final currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception(
        "User not logged in",
      );
    }

    final updatedRequest =
    JoinRequestModel(
      id: request.id,
      invitationId: request.invitationId,
      villaId: request.villaId,
      userId: request.userId,
      status: JoinRequestStatus.rejected,
      createdAt: request.createdAt,
      respondedAt: DateTime.now(),
      respondedBy: currentUser.uid,
    );

    await ref
        .read(joinRequestRepositoryProvider)
        .updateJoinRequest(
      updatedRequest,
    );

    // ---------------------------------------------------------
    // Refresh pending requests
    // ---------------------------------------------------------

    ref.invalidate(
      villaJoinRequestsProvider,
    );
  }
}