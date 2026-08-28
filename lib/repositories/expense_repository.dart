import '../models/expense_model.dart';
import '../services/expense_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';


class ExpenseRepository {


  final ExpenseService _service;


  ExpenseRepository(
      this._service,
      );



  Future<String> createExpense(
      ExpenseModel expense,
      ){

    return _service.createExpense(
      expense,
    );

  }



  Future<ExpensePage> getVillaExpenses(
      String villaId, {
        int limit = 15,
        DocumentSnapshot? lastDocument,
      }) {

    return _service.getVillaExpenses(
      villaId,
      limit: limit,
      lastDocument: lastDocument,
    );
  }

  Future<List<ExpenseModel>> getUserExpenses(
      String userId,
      ) {

    return _service.getUserExpenses(
      userId,
    );

  }

  Future<List<ExpenseModel>> getExpensesBetweenUsers({

    required String user1,

    required String user2,

  }) async {


    return await _service.getExpensesBetweenUsers(

      user1:user1,

      user2:user2,

    );


  }

  Future<void> voidExpense({

    required String expenseId,

    required String userId,

  }) async {


    await _service.voidExpense(

      expenseId: expenseId,

      userId: userId,

    );


  }

  Future<ExpenseModel?> getExpenseById(
      String expenseId,
      ) {

    return _service.getExpenseById(
      expenseId,
    );
  }

  Future<List<ExpenseModel>> getExpensesByIds(
      List<String> expenseIds,
      ) {

    return _service.getExpensesByIds(
      expenseIds,
    );

  }

}