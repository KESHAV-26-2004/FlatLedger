import '../models/expense_split_model.dart';
import 'api_client.dart';

class ExpenseSplitService {
  final ApiClient _api;

  ExpenseSplitService({ApiClient? apiClient})
      : _api = apiClient ?? ApiClient();

  Future<List<ExpenseSplitModel>> getExpenseSplits(String expenseId) async {
    final res = await _api.get('/expenses/$expenseId/splits');
    final list = res['splits'];
    if (list is! List) return [];

    return list
        .whereType<Map<String, dynamic>>()
        .map((raw) => ExpenseSplitModel.fromMap(raw, raw['id'] as String? ?? ''))
        .toList();
  }
}
