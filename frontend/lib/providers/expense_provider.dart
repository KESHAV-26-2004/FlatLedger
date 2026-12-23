import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/expense_repository.dart';
import '../services/expense_service.dart';
import 'api_provider.dart';

final expenseServiceProvider = Provider<ExpenseService>((ref) {
  return ExpenseService(
    apiClient: ref.read(apiClientProvider),
  );
});

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepository(
    ref.read(expenseServiceProvider),
  );
});
