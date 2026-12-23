import '../providers/refresh_provider.dart';
import '../services/expense_service.dart';

class ExpenseRevokeService {
  final ExpenseService expenseService;
  final AppRefresh appRefresh;

  ExpenseRevokeService({
    required this.expenseService,
    required this.appRefresh,
  });

  Future<void> revokeExpense({
    required String expenseId,
    required String userId,
    required String villaId,
    String? idempotencyKey,
  }) async {
    final affectedUserIds = await expenseService.revokeExpense(
      villaId: villaId,
      expenseId: expenseId,
      idempotencyKey: idempotencyKey,
    );

    appRefresh.afterExpenseRevoked(
      villaId: villaId,
      affectedUserIds: affectedUserIds,
    );
  }
}
