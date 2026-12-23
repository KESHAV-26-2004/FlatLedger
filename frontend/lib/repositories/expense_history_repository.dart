import '../repositories/expense_repository.dart';
import '../services/expense_service.dart';

class ExpenseHistoryRepository {
  final ExpenseRepository expenseRepository;

  ExpenseHistoryRepository({
    required this.expenseRepository,
  });

  Future<ExpensePage> getVillaExpenses(
    String villaId, {
    int limit = 15,
    String? lastDocument,
    String? paidBy,
  }) {
    return expenseRepository.getVillaExpenses(
      villaId,
      limit: limit,
      lastDocument: lastDocument,
      paidBy: paidBy,
    );
  }
}
