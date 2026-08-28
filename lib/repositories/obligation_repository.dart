import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/obligation_model.dart';
import '../services/obligation_service.dart';


class ObligationRepository {


  final ObligationService _service;


  ObligationRepository(
      this._service,
      );



  Future<String> createObligation(
      ObligationModel obligation,
      ){

    return _service.createObligation(
      obligation,
    );

  }




  Future<List<ObligationModel>> getVillaObligations(
      String villaId,
      ){

    return _service.getVillaObligations(
      villaId,
    );

  }

  Stream<List<ObligationModel>> watchVillaObligations(
      String villaId,
      ) {
    return _service.watchVillaObligations(
      villaId,
    );
  }

  Future<void> updateObligationPayment({

    required String id,

    required double remainingAmount,

    required String status,

  }) async {


    await FirebaseFirestore.instance

        .collection("obligations")

        .doc(id)

        .update({

      "remainingAmount": remainingAmount,

      "status": status,

      "settled": status == "settled",

    });


  }

  Future<List<ObligationModel>> getBetweenUsers({

    required String villaId,

    required String user1,

    required String user2,

  }) async {

    final allUser1 =
    await _service.getUserObligations(
      user1,
      villaId: villaId,
    );


    final allUser2 =
    await _service.getUserObligations(
      user2,
      villaId: villaId,
    );


    final result =
    <ObligationModel>[];


    for (final obligation in allUser1) {

      if (

      (obligation.fromUserId == user1 &&
          obligation.toUserId == user2)

          ||

          (obligation.fromUserId == user2 &&
              obligation.toUserId == user1)

      ) {

        result.add(
          obligation,
        );

      }

    }


    for (final obligation in allUser2) {

      if (

      !result.any(
            (item) =>
        item.id == obligation.id,
      )

          &&

          (

              (obligation.fromUserId == user1 &&
                  obligation.toUserId == user2)

                  ||

                  (obligation.fromUserId == user2 &&
                      obligation.toUserId == user1)

          )

      ) {

        result.add(
          obligation,
        );

      }

    }


    return result;
  }

  Future<List<ObligationModel>> getExpenseObligations(

      String expenseId,

      ) async {


    final snapshot =

    await FirebaseFirestore.instance

        .collection("obligations")

        .where(
      "expenseId",
      isEqualTo: expenseId,
    )

        .get();



    return snapshot.docs

        .map(

          (doc)=>

          ObligationModel.fromMap(

            doc.data(),

            doc.id,

          ),

    )

        .toList();


  }

  Future<void> cancelObligation(
      String id,
      ) async {

    await FirebaseFirestore.instance
        .collection("obligations")
        .doc(id)
        .update({
      "remainingAmount": 0,
      "status": ObligationStatus.cancelled.name,
      "settled": false,
    });

  }

  Future<String> createReversalObligation({
    required ObligationModel original,
    required double amount,
  }) async {

    final reversal = ObligationModel(
      id: '',
      villaId: original.villaId,
      expenseId: original.expenseId,

      // Reverse the direction.
      fromUserId: original.toUserId,
      toUserId: original.fromUserId,

      amount: amount,
      remainingAmount: amount,

      status: ObligationStatus.reversal,

      reversedObligationId: original.id,
    );

    return createObligation(reversal);
  }

  Future<void> checkAndApplyOffsetForPair({
    required String villaId,
    required String user1,
    required String user2,
  }) {
    return _service.checkAndApplyOffsetForPair(
      villaId: villaId,
      user1: user1,
      user2: user2,
    );
  }


}