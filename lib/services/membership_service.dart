import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_collections.dart';
import '../models/membership_model.dart';

class MembershipService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<MembershipModel>> getUserMemberships(String userId) async {
    final snapshot =
        await _firestore
            .collection(FirestoreCollections.memberships)
            .where('userId', isEqualTo: userId)
            .where('active', isEqualTo: true)
            .get();

    return snapshot.docs.map((doc) {
      return MembershipModel.fromMap(doc.data(), doc.id);
    }).toList();
  }

  Future<void> createMembership(
      MembershipModel membership,
      ) async {

    final existingMembership =
    await getMembership(
      villaId: membership.villaId,
      userId: membership.userId,
    );

    if (existingMembership != null) {
      throw StateError(
        'User is already a member of this villa.',
      );
    }

    await _firestore
        .collection(FirestoreCollections.memberships)
        .add(
      membership.toMap(),
    );
  }

  Future<List<MembershipModel>> getVillaMembers(String villaId) async {
    final snapshot =
        await _firestore
            .collection(FirestoreCollections.memberships)
            .where('villaId', isEqualTo: villaId)
            .where('active', isEqualTo: true)
            .get();

    return snapshot.docs.map((doc) {
      return MembershipModel.fromMap(doc.data(), doc.id);
    }).toList();
  }

  Future<MembershipModel?> getMembership({
    required String villaId,
    required String userId,
  }) async {
    final snapshot =
        await _firestore
            .collection(FirestoreCollections.memberships)
            .where('villaId', isEqualTo: villaId)
            .where('userId', isEqualTo: userId)
            .where('active', isEqualTo: true)
            .limit(1)
            .get();

    if (snapshot.docs.isEmpty) {
      return null;
    }

    final doc = snapshot.docs.first;

    return MembershipModel.fromMap(doc.data(), doc.id);
  }

  Future<void> removeMember(String membershipId) async {
    await _firestore
        .collection(FirestoreCollections.memberships)
        .doc(membershipId)
        .update({'active': false, 'leftAt': FieldValue.serverTimestamp()});
  }

  Stream<List<MembershipModel>> watchUserMemberships(
      String userId,
      ) {

    return _firestore
        .collection(
      FirestoreCollections.memberships,
    )
        .where(
      'userId',
      isEqualTo: userId,
    )
        .where(
      'active',
      isEqualTo: true,
    )
        .snapshots()
        .map((snapshot) {

      return snapshot.docs.map((doc) {

        return MembershipModel.fromMap(
          doc.data(),
          doc.id,
        );

      }).toList();

    });
  }

  Stream<List<MembershipModel>> watchVillaMembers(
      String villaId,
      ) {

    return _firestore
        .collection(
      FirestoreCollections.memberships,
    )
        .where(
      'villaId',
      isEqualTo: villaId,
    )
        .where(
      'active',
      isEqualTo: true,
    )
        .snapshots()
        .map((snapshot) {

      return snapshot.docs.map((doc) {

        return MembershipModel.fromMap(
          doc.data(),
          doc.id,
        );

      }).toList();

    });
  }

}
