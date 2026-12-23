import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/expense_split_model.dart';
import '../repositories/expense_split_repository.dart';
import '../services/expense_split_service.dart';
import 'api_provider.dart';

final expenseSplitServiceProvider = Provider<ExpenseSplitService>((ref) {
  return ExpenseSplitService(
    apiClient: ref.read(apiClientProvider),
  );
});

final expenseSplitRepositoryProvider = Provider<ExpenseSplitRepository>((ref) {
  return ExpenseSplitRepository(
    ref.read(expenseSplitServiceProvider),
  );
});

final expenseSplitsProvider =
    FutureProvider.family<List<ExpenseSplitModel>, String>((
      ref,
      expenseId,
    ) async {
      return ref
          .read(expenseSplitRepositoryProvider)
          .getExpenseSplits(expenseId);
    });
