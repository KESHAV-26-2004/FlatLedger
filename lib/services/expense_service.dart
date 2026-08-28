import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_collections.dart';
import '../models/expense_model.dart';

class ExpensePage {
  final List<ExpenseModel> expenses;
  final DocumentSnapshot? lastDocument;

  ExpensePage({
    required this.expenses,
    required this.lastDocument,
  });
}

class ExpenseService {


  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;



  Future<String> createExpense(
      ExpenseModel expense,
      ) async {


    final doc =
    await _firestore
        .collection(
      FirestoreCollections.expenses,
    )
        .add(
      expense.toMap(),
    );


    return doc.id;

  }

  Future<ExpensePage> getVillaExpenses(
      String villaId, {
        int limit = 15,
        DocumentSnapshot? lastDocument,
      }) async {

    Query query = _firestore
        .collection(FirestoreCollections.expenses)
        .where(
      'villaId',
      isEqualTo: villaId,
    )
        .orderBy(
      'createdAt',
      descending: true,
    )
        .limit(limit);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    final snapshot = await query.get();

    final expenses = snapshot.docs.map((doc) {
      return ExpenseModel.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    }).toList();

    return ExpensePage(
      expenses: expenses,
      lastDocument: snapshot.docs.isNotEmpty
          ? snapshot.docs.last
          : null,
    );
  }

  Future<List<ExpenseModel>> getUserExpenses(
      String userId,
      ) async {


    final snapshot =
    await _firestore
        .collection(
      FirestoreCollections.expenses,
    )
        .where(
      'paidBy',
      isEqualTo: userId,
    )
        .get();



    return snapshot.docs.map((doc){


      return ExpenseModel.fromMap(
        doc.data(),
        doc.id,
      );


    }).toList();


  }

  Future<List<ExpenseModel>> getExpensesBetweenUsers({

    required String user1,

    required String user2,

  }) async {


    final snapshot =

    await _firestore

        .collection(
      FirestoreCollections.expenses,
    )

        .where(

      'paidBy',

      whereIn:[

        user1,

        user2,

      ],

    )

        .where(

      'status',

      isEqualTo:
      ExpenseStatus.active.name,

    )

        .get();




    return snapshot.docs.map((doc){


      return ExpenseModel.fromMap(

        doc.data(),

        doc.id,

      );


    }).toList();


  }

  Future<void> voidExpense({

    required String expenseId,

    required String userId,

  }) async {


    await _firestore

        .collection(
      FirestoreCollections.expenses,
    )

        .doc(expenseId)

        .update({

      'status':
      ExpenseStatus.voided.name,


      'voidedBy':
      userId,


      'voidedAt':
      DateTime.now(),


      'updatedAt':
      DateTime.now(),

    });


  }

  Future<ExpenseModel?> getExpenseById(
      String expenseId,
      ) async {

    final doc =
    await _firestore
        .collection(
      FirestoreCollections.expenses,
    )
        .doc(expenseId)
        .get();

    if (!doc.exists) {
      return null;
    }

    return ExpenseModel.fromMap(
      doc.data()!,
      doc.id,
    );
  }

  Future<List<ExpenseModel>> getExpensesByIds(
      List<String> expenseIds,
      ) async {

    if (expenseIds.isEmpty) {
      return [];
    }

    final result = <ExpenseModel>[];

    for (
    int i = 0;
    i < expenseIds.length;
    i += 30
    ) {

      final end =
      (i + 30 < expenseIds.length)
          ? i + 30
          : expenseIds.length;

      final chunk =
      expenseIds.sublist(
        i,
        end,
      );

      final snapshot =
      await _firestore
          .collection(
        FirestoreCollections.expenses,
      )
          .where(
        FieldPath.documentId,
        whereIn: chunk,
      )
          .get();

      for (final doc in snapshot.docs) {

        result.add(
          ExpenseModel.fromMap(
            doc.data(),
            doc.id,
          ),
        );

      }

    }

    return result;
  }


}