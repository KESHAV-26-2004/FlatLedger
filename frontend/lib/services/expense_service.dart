import 'package:uuid/uuid.dart';

import '../models/expense_model.dart';
import '../models/expense_split_model.dart';
import 'api_client.dart';

class ExpensePage {
  final List<ExpenseModel> expenses;
  final String? lastDocument;

  ExpensePage({
    required this.expenses,
    required this.lastDocument,
  });
}

class ExpenseService {
  final ApiClient _api;
  final Uuid _uuid;

  ExpenseService({ApiClient? apiClient, Uuid? uuid})
      : _api = apiClient ?? ApiClient(),
        _uuid = uuid ?? const Uuid();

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
  }) async {
    final res = await _api.post(
      '/villas/$villaId/expenses',
      idempotencyKey: idempotencyKey ?? _uuid.v4(),
      body: {
        'title': title,
        'description': description,
        if (category != null) 'category': category,
        'amount': amount,
        'paidBy': paidBy,
        'splitUsers': splitUsers,
        'splitType': splitType.name,
        if (exactAmounts != null) 'exactAmounts': exactAmounts,
        if (shares != null) 'shares': shares,
      },
    );
    final raw = res['expense'] as Map<String, dynamic>?;
    return (raw?['id'] as String?) ?? '';
  }

  Future<bool> checkExpenseRecorded({
    required String villaId,
    required String idempotencyKey,
  }) async {
    final res = await _api.get(
      '/villas/$villaId/expenses/status',
      query: {'key': idempotencyKey},
    );
    return res['found'] == true;
  }

  Future<ExpensePage> getVillaExpenses(
    String villaId, {
    int limit = 15,
    String? lastDocument,
    String? paidBy,
  }) async {
    final res = await _api.get(
      '/villas/$villaId/expenses',
      query: {
        'limit': '$limit',
        if (lastDocument != null) 'cursor': lastDocument,
        if (paidBy != null) 'paidBy': paidBy,
      },
    );

    final list = res['expenses'];
    final expenses = (list is List)
        ? list
            .whereType<Map<String, dynamic>>()
            .map((raw) => ExpenseModel.fromMap(raw, raw['id'] as String? ?? ''))
            .toList()
        : <ExpenseModel>[];

    return ExpensePage(
      expenses: expenses,
      lastDocument: res['nextCursor'] as String?,
    );
  }

  Future<ExpenseModel?> getExpenseById({
    required String villaId,
    required String expenseId,
  }) async {
    final res = await _api.get('/villas/$villaId/expenses/$expenseId');
    final raw = res['expense'];
    if (raw is! Map<String, dynamic>) return null;
    return ExpenseModel.fromMap(raw, raw['id'] as String? ?? expenseId);
  }

  Future<List<String>> revokeExpense({
    required String villaId,
    required String expenseId,
    String? idempotencyKey,
  }) async {
    final res = await _api.post(
      '/villas/$villaId/expenses/$expenseId/revoke',
      idempotencyKey: idempotencyKey ?? _uuid.v4(),
    );
    final affected = res['affectedUserIds'];
    if (affected is List) {
      return affected.map((e) => e.toString()).toList();
    }
    return [];
  }
}
