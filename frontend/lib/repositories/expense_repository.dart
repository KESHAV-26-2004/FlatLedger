import '../models/expense_model.dart';
import '../models/expense_split_model.dart';
import '../services/expense_service.dart';

class ExpenseRepository {
  final ExpenseService _service;

  ExpenseRepository(this._service);

  Future<String> createExpenseViaApi({
    required String villaId,
    required String title,
    required String description,
    String? category,
    required double amount,
    required String paidBy,
    required List<String> splitUsers,
    required SplitType splitType,
    Map<String, double>? exactAmounts,
    Map<String, double>? shares,
    String? idempotencyKey,
  }) {
    return _service.createExpenseViaApi(
      villaId: villaId,
      title: title,
      description: description,
      category: category,
      amount: amount,
      paidBy: paidBy,
      splitUsers: splitUsers,
      splitType: splitType,
      exactAmounts: exactAmounts,
      shares: shares,
      idempotencyKey: idempotencyKey,
    );
  }

  Future<bool> checkExpenseRecorded({
    required String villaId,
    required String idempotencyKey,
  }) {
    return _service.checkExpenseRecorded(
      villaId: villaId,
      idempotencyKey: idempotencyKey,
    );
  }

  Future<ExpensePage> getVillaExpenses(
    String villaId, {
    int limit = 15,
    String? lastDocument,
    String? paidBy,
  }) {
    return _service.getVillaExpenses(
      villaId,
      limit: limit,
      lastDocument: lastDocument,
      paidBy: paidBy,
    );
  }

  Future<ExpenseModel?> getExpenseById({
    required String villaId,
    required String expenseId,
  }) {
    return _service.getExpenseById(
      villaId: villaId,
      expenseId: expenseId,
    );
  }
}
