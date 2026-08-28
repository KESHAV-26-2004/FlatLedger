import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_collections.dart';
import '../models/invitation_model.dart';



class InvitationService {


  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;



  Future<String> createInvitation(
      InvitationModel invitation,
      ) async {


    final doc =
    await _firestore
        .collection(
      FirestoreCollections.invitations,
    )
        .add(
      invitation.toMap(),
    );


    return doc.id;

  }





  Future<InvitationModel?> getInvitationByToken(
      String token,
      ) async {


    final snapshot =
    await _firestore
        .collection(
      FirestoreCollections.invitations,
    )
        .where(
      'token',
      isEqualTo: token,
    )
        .limit(1)
        .get();



    if(snapshot.docs.isEmpty){

      return null;

    }



    final doc =
        snapshot.docs.first;



    return InvitationModel.fromMap(
      doc.data(),
      doc.id,
    );

  }



  Future<void> updateInvitation(
      String id,
      Map<String,dynamic> data,
      ) async {


    await _firestore
        .collection(
      FirestoreCollections.invitations,
    )
        .doc(id)
        .update(data);


  }

  Future<List<InvitationModel>> getVillaInvitations(
      String villaId,
      ) async {

    final snapshot =
    await _firestore
        .collection(
      FirestoreCollections.invitations,
    )
        .where(
      'villaId',
      isEqualTo: villaId,
    )
        .where(
      'status',
      isEqualTo: InvitationStatus.pending.name,
    )
        .get();

    final now = DateTime.now();

    final invitations = <InvitationModel>[];

    for (final doc in snapshot.docs) {

      final invitation =
      InvitationModel.fromMap(
        doc.data(),
        doc.id,
      );

      // Expired
      if (!invitation.expiresAt.isAfter(now)) {
        continue;
      }

      // Maximum number of uses reached
      if (invitation.usedCount >=
          invitation.maxUses) {
        continue;
      }

      invitations.add(
        invitation,
      );
    }

    return invitations;
  }

  Future<InvitationModel?> getInvitationById(
      String id,
      ) async {

    final doc =
    await _firestore
        .collection(
      FirestoreCollections.invitations,
    )
        .doc(id)
        .get();

    if (!doc.exists) {
      return null;
    }

    return InvitationModel.fromMap(
      doc.data()!,
      doc.id,
    );
  }

}