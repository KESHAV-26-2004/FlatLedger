import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/expense_revoke_service.dart';
import 'expense_provider.dart';
import 'refresh_provider.dart';

final expenseRevokeProvider = Provider<ExpenseRevokeService>((ref) {
  return ExpenseRevokeService(
    expenseService: ref.read(expenseServiceProvider),
    appRefresh: ref.read(appRefreshProvider),
  );
});
