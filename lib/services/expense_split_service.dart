import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_collections.dart';
import '../models/expense_split_model.dart';



class ExpenseSplitService {


  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;



  Future<String> createExpenseSplit(
      ExpenseSplitModel split,
      ) async {


    final doc =
    await _firestore
        .collection(
      FirestoreCollections.expenseSplits,
    )
        .add(
      split.toMap(),
    );


    return doc.id;

  }





  Future<List<ExpenseSplitModel>> getExpenseSplits(
      String expenseId,
      ) async {


    final snapshot =
    await _firestore
        .collection(
      FirestoreCollections.expenseSplits,
    )
        .where(
      'expenseId',
      isEqualTo: expenseId,
    )
        .where(
      'active',
      isEqualTo: true,
    )
        .get();



    return snapshot.docs.map((doc){


      return ExpenseSplitModel.fromMap(
        doc.data(),
        doc.id,
      );


    }).toList();


  }

  Future<List<ExpenseSplitModel>> getExpenseSplitsForExpenses(
      List<String> expenseIds,
      ) async {
    if (expenseIds.isEmpty) {
      return [];
    }

    final List<ExpenseSplitModel> result = [];

    // Firestore whereIn has a limit, so process IDs in chunks.
    const chunkSize = 30;

    for (int i = 0; i < expenseIds.length; i += chunkSize) {
      final chunk = expenseIds.sublist(
        i,
        (i + chunkSize > expenseIds.length)
            ? expenseIds.length
            : i + chunkSize,
      );

      final snapshot = await _firestore
          .collection(
        FirestoreCollections.expenseSplits,
      )
          .where(
        'expenseId',
        whereIn: chunk,
      )
          .where(
        'active',
        isEqualTo: true,
      )
          .get();

      result.addAll(
        snapshot.docs.map(
              (doc) => ExpenseSplitModel.fromMap(
            doc.data(),
            doc.id,
          ),
        ),
      );
    }

    return result;
  }



}