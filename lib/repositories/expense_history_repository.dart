import '../repositories/expense_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/expense_service.dart';

class ExpenseHistoryRepository {


  final ExpenseRepository expenseRepository;


  ExpenseHistoryRepository({

    required this.expenseRepository,

  });



  Future<ExpensePage> getVillaExpenses(
      String villaId, {
        int limit = 15,
        DocumentSnapshot? lastDocument,
      }) {

    return expenseRepository.getVillaExpenses(
      villaId,
      limit: limit,
      lastDocument: lastDocument,
    );
  }


}