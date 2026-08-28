import '../models/expense_split_model.dart';
import '../services/expense_split_service.dart';



class ExpenseSplitRepository {


  final ExpenseSplitService _service;


  ExpenseSplitRepository(
      this._service,
      );



  Future<String> createExpenseSplit(
      ExpenseSplitModel split,
      ){

    return _service.createExpenseSplit(
      split,
    );

  }



  Future<List<ExpenseSplitModel>> getExpenseSplits(
      String expenseId,
      ){

    return _service.getExpenseSplits(
      expenseId,
    );

  }

  Future<List<ExpenseSplitModel>> getExpenseSplitsForExpenses(
      List<String> expenseIds,
      ) {
    return _service.getExpenseSplitsForExpenses(
      expenseIds,
    );
  }


}