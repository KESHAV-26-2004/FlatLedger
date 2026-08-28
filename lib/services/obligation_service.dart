import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_collections.dart';
import '../models/obligation_model.dart';

class ObligationService {

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;


  Future<String> createObligation(
      ObligationModel obligation,
      ) async {

    final doc =
    await _firestore
        .collection(
      FirestoreCollections.obligations,
    )
        .add(
      obligation.toMap(),
    );

    return doc.id;
  }


  Future<List<ObligationModel>> getVillaObligations(
      String villaId,
      ) async {

    final snapshot =
    await _firestore
        .collection(
      FirestoreCollections.obligations,
    )
        .where(
      'villaId',
      isEqualTo: villaId,
    )
        .where(
      'status',
      whereIn: [
        ObligationStatus.open.name,
        ObligationStatus.partial.name,
        ObligationStatus.reversal.name,
      ],
    )
        .get();

    return snapshot.docs.map((doc) {

      return ObligationModel.fromMap(
        doc.data(),
        doc.id,
      );

    }).toList();
  }


  // ===========================================================
  // USER OBLIGATIONS
  // ===========================================================

  Future<List<ObligationModel>> getUserObligations(
      String userId, {
        String? villaId,
      }) async {

    Query query =
    _firestore
        .collection(
      FirestoreCollections.obligations,
    )
        .where(
      'fromUserId',
      isEqualTo: userId,
    );

    if (villaId != null) {

      query = query.where(
        'villaId',
        isEqualTo: villaId,
      );

    }

    final snapshot =
    await query.get();

    return snapshot.docs.map((doc) {

      return ObligationModel.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );

    }).toList();
  }


  Stream<List<ObligationModel>> watchVillaObligations(
      String villaId,
      ) {

    return _firestore
        .collection(
      FirestoreCollections.obligations,
    )
        .where(
      'villaId',
      isEqualTo: villaId,
    )
        .where(
      'status',
      whereIn: [
        ObligationStatus.open.name,
        ObligationStatus.partial.name,
        ObligationStatus.reversal.name,
      ],
    )
        .snapshots()
        .map((snapshot) {

      return snapshot.docs.map((doc) {

        return ObligationModel.fromMap(
          doc.data(),
          doc.id,
        );

      }).toList();

    });
  }


  // ===========================================================
  // OFFSET
  // ===========================================================

  Future<void> checkAndApplyOffsetForPair({
    required String villaId,
    required String user1,
    required String user2,
  }) async {

    if (user1 == user2) {
      return;
    }

    await _firestore.runTransaction(
          (transaction) async {

        final query1 =
        _firestore
            .collection(
          FirestoreCollections.obligations,
        )
            .where(
          'villaId',
          isEqualTo: villaId,
        )
            .where(
          'fromUserId',
          isEqualTo: user1,
        )
            .where(
          'toUserId',
          isEqualTo: user2,
        )
            .where(
          'status',
          whereIn: [
            ObligationStatus.open.name,
            ObligationStatus.partial.name,
            ObligationStatus.reversal.name,
          ],
        );


        final query2 =
        _firestore
            .collection(
          FirestoreCollections.obligations,
        )
            .where(
          'villaId',
          isEqualTo: villaId,
        )
            .where(
          'fromUserId',
          isEqualTo: user2,
        )
            .where(
          'toUserId',
          isEqualTo: user1,
        )
            .where(
          'status',
          whereIn: [
            ObligationStatus.open.name,
            ObligationStatus.partial.name,
            ObligationStatus.reversal.name,
          ],
        );


        final snapshots =
        await Future.wait([
          query1.get(),
          query2.get(),
        ]);


        final snapshot1 =
        snapshots[0];

        final snapshot2 =
        snapshots[1];


        if (
        snapshot1.docs.isEmpty ||
            snapshot2.docs.isEmpty
        ) {
          return;
        }


        final obligations1 =
        snapshot1.docs
            .map(
              (doc) =>
              ObligationModel.fromMap(
                doc.data()
                as Map<String, dynamic>,
                doc.id,
              ),
        )
            .where(
              (obligation) =>
          obligation.remainingAmount > 0.009,
        )
            .toList();


        final obligations2 =
        snapshot2.docs
            .map(
              (doc) =>
              ObligationModel.fromMap(
                doc.data()
                as Map<String, dynamic>,
                doc.id,
              ),
        )
            .where(
              (obligation) =>
          obligation.remainingAmount > 0.009,
        )
            .toList();


        if (
        obligations1.isEmpty ||
            obligations2.isEmpty
        ) {
          return;
        }


        obligations1.sort(
              (a, b) =>
              a.createdAt.compareTo(
                b.createdAt,
              ),
        );


        obligations2.sort(
              (a, b) =>
              a.createdAt.compareTo(
                b.createdAt,
              ),
        );


        final total1 =
        obligations1.fold<double>(
          0.0,
              (sum, obligation) =>
          sum + obligation.remainingAmount,
        );


        final total2 =
        obligations2.fold<double>(
          0.0,
              (sum, obligation) =>
          sum + obligation.remainingAmount,
        );


        final offsetAmount =
        total1 < total2
            ? total1
            : total2;


        if (offsetAmount <= 0.009) {
          return;
        }


        double remainingOffset1 =
            offsetAmount;


        for (final obligation
        in obligations1) {

          if (remainingOffset1 <= 0.009) {
            break;
          }


          final deduction =
          remainingOffset1 <
              obligation.remainingAmount
              ? remainingOffset1
              : obligation.remainingAmount;


          final newRemaining =
              obligation.remainingAmount -
                  deduction;


          final fullyOffset =
              newRemaining <= 0.009;


          final ref =
          _firestore
              .collection(
            FirestoreCollections.obligations,
          )
              .doc(obligation.id);


          transaction.update(
            ref,
            {
              'remainingAmount':
              fullyOffset
                  ? 0.0
                  : newRemaining,

              'status':
              fullyOffset
                  ? ObligationStatus.offset.name
                  : ObligationStatus.partial.name,

              'settled':
              false,
            },
          );


          remainingOffset1 -= deduction;
        }


        double remainingOffset2 =
            offsetAmount;


        for (final obligation
        in obligations2) {

          if (remainingOffset2 <= 0.009) {
            break;
          }


          final deduction =
          remainingOffset2 <
              obligation.remainingAmount
              ? remainingOffset2
              : obligation.remainingAmount;


          final newRemaining =
              obligation.remainingAmount -
                  deduction;


          final fullyOffset =
              newRemaining <= 0.009;


          final ref =
          _firestore
              .collection(
            FirestoreCollections.obligations,
          )
              .doc(obligation.id);


          transaction.update(
            ref,
            {
              'remainingAmount':
              fullyOffset
                  ? 0.0
                  : newRemaining,

              'status':
              fullyOffset
                  ? ObligationStatus.offset.name
                  : ObligationStatus.partial.name,

              'settled':
              false,
            },
          );


          remainingOffset2 -= deduction;
        }

      },
    );
  }
}