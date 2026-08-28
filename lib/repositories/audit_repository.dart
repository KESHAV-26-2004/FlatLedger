import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_collections.dart';
import '../models/audit_model.dart';

class AuditRepository {
  final FirebaseFirestore _firestore;

  AuditRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String,dynamic>> auditRef(String villaId) {
    return _firestore
        .collection(FirestoreCollections.villas)
        .doc(villaId)
        .collection(FirestoreCollections.auditLogs);
  }

  String newAuditId(String villaId) {
    return auditRef(villaId).doc().id;
  }

  Future<void> create(
      AuditModel audit) async {

    await auditRef(audit.villaId)
        .doc(audit.id)
        .set(
        audit.toMap()
    );

  }

  Stream<List<AuditModel>> watchAuditLogs({
    required String villaId,
    int limit = 50,
  }) {

    return auditRef(villaId)
        .orderBy(
        'createdAt',
        descending:true
    )
        .limit(limit)
        .snapshots()
        .map(
          (snapshot)=>snapshot.docs
          .map(
            (doc)=>AuditModel.fromMap(
            doc.data(),
            doc.id
        ),
      )
          .toList(),
    );

  }

  Future<List<AuditModel>> getRecentAuditLogs({
    required String villaId,
    int limit = 50,
  }) async {

    final snapshot =
    await auditRef(villaId)
        .orderBy(
        'createdAt',
        descending:true
    )
        .limit(limit)
        .get();

    return snapshot.docs
        .map(
          (doc)=>AuditModel.fromMap(
          doc.data(),
          doc.id
      ),
    )
        .toList();

  }

  Future<void> createBatch(
      List<AuditModel> logs) async {

    final batch =
    _firestore.batch();

    for(final log in logs){

      batch.set(
        auditRef(log.villaId)
            .doc(log.id),
        log.toMap(),
      );

    }

    await batch.commit();

  }
}