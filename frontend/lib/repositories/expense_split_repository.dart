import '../models/expense_split_model.dart';
import '../services/expense_split_service.dart';

class ExpenseSplitRepository {
  final ExpenseSplitService _service;

  ExpenseSplitRepository(this._service);

  Future<List<ExpenseSplitModel>> getExpenseSplits(String expenseId) {
    return _service.getExpenseSplits(expenseId);
  }
}
