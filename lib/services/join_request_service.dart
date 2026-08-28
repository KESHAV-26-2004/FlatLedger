import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_collections.dart';
import '../models/join_request_model.dart';
import '../models/invitation_model.dart';
import '../models/membership_model.dart';



class JoinRequestService {


  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;



  Future<void> createJoinRequest(
      JoinRequestModel request,
      ) async {


    final doc =
    _firestore
        .collection(
      FirestoreCollections.joinRequests,
    )
        .doc();



    await doc.set(
      request.toMap(),
    );


  }





  Future<List<JoinRequestModel>> getVillaJoinRequests(
      String villaId,
      ) async {


    final snapshot =
    await _firestore
        .collection(
      FirestoreCollections.joinRequests,
    )
        .where(
      'villaId',
      isEqualTo: villaId,
    )
        .where(
      'status',
      isEqualTo: JoinRequestStatus.pending.name,
    )
        .get();



    return snapshot.docs.map((doc){


      return JoinRequestModel.fromMap(
        doc.data(),
        doc.id,
      );


    }).toList();


  }




  Future<void> updateJoinRequest(
      JoinRequestModel request,
      ) async {


    await _firestore
        .collection(
      FirestoreCollections.joinRequests,
    )
        .doc(
      request.id,
    )
        .update(
      request.toMap(),
    );


  }

  Future<void> acceptJoinRequest({
    required JoinRequestModel request,
    required MembershipModel membership,
    required InvitationModel invitation,
    required String respondedBy,
    required DateTime respondedAt,
  }) async {

    final requestRef = _firestore
        .collection(
      FirestoreCollections.joinRequests,
    )
        .doc(request.id);

    final membershipRef = _firestore
        .collection(
      FirestoreCollections.memberships,
    )
        .doc();

    final invitationRef = _firestore
        .collection(
      FirestoreCollections.invitations,
    )
        .doc(invitation.id);

    await _firestore.runTransaction((transaction) async {

      // ---------------------------------------------------------
      // Re-read invitation INSIDE transaction.
      //
      // This prevents two admins from consuming the same
      // final invitation slot at the same time.
      // ---------------------------------------------------------

      final invitationSnapshot =
      await transaction.get(invitationRef);

      if (!invitationSnapshot.exists) {
        throw Exception(
          "Invitation no longer exists",
        );
      }

      final currentInvitation =
      InvitationModel.fromMap(
        invitationSnapshot.data()!,
        invitationSnapshot.id,
      );

      final now = DateTime.now();

      // ---------------------------------------------------------
      // Validate invitation again
      // ---------------------------------------------------------

      if (currentInvitation.status !=
          InvitationStatus.pending) {

        throw Exception(
          "Invitation is no longer active",
        );
      }

      if (!currentInvitation.expiresAt.isAfter(now)) {

        throw Exception(
          "Invitation has expired",
        );
      }

      if (currentInvitation.usedCount >=
          currentInvitation.maxUses) {

        throw Exception(
          "Invitation usage limit reached",
        );
      }

      // ---------------------------------------------------------
      // Consume exactly ONE use
      // ---------------------------------------------------------

      final newUsedCount =
          currentInvitation.usedCount + 1;

      transaction.update(
        invitationRef,
        {
          'usedCount': newUsedCount,
          'status':
          newUsedCount >=
              currentInvitation.maxUses
              ? InvitationStatus.accepted.name
              : InvitationStatus.pending.name,
        },
      );

      // ---------------------------------------------------------
      // Accept join request
      // ---------------------------------------------------------

      transaction.update(
        requestRef,
        {
          ...request.toMap(),
          'status':
          JoinRequestStatus.accepted.name,
          'respondedAt': respondedAt,
          'respondedBy': respondedBy,
        },
      );

      // ---------------------------------------------------------
      // Create membership
      // ---------------------------------------------------------

      transaction.set(
        membershipRef,
        membership.toMap(),
      );
    });
  }

  Stream<List<JoinRequestModel>> watchVillaJoinRequests(
      String villaId,
      ) {

    return _firestore
        .collection(
      FirestoreCollections.joinRequests,
    )
        .where(
      'villaId',
      isEqualTo: villaId,
    )
        .where(
      'status',
      isEqualTo: JoinRequestStatus.pending.name,
    )
        .snapshots()
        .map((snapshot) {

      return snapshot.docs.map((doc) {

        return JoinRequestModel.fromMap(
          doc.data(),
          doc.id,
        );

      }).toList();

    });
  }

  Stream<List<JoinRequestModel>> watchUserJoinRequests(
      String userId,
      ) {

    return _firestore
        .collection(
      FirestoreCollections.joinRequests,
    )
        .where(
      'userId',
      isEqualTo: userId,
    )
        .snapshots()
        .map((snapshot) {

      return snapshot.docs.map((doc) {

        return JoinRequestModel.fromMap(
          doc.data(),
          doc.id,
        );

      }).toList();

    });
  }

  Future<bool> hasPendingJoinRequest({
    required String villaId,
    required String userId,
  }) async {

    final snapshot =
    await _firestore
        .collection(
      FirestoreCollections.joinRequests,
    )
        .where(
      'villaId',
      isEqualTo: villaId,
    )
        .where(
      'userId',
      isEqualTo: userId,
    )
        .where(
      'status',
      isEqualTo: JoinRequestStatus.pending.name,
    )
        .limit(1)
        .get();

    return snapshot.docs.isNotEmpty;
  }


}