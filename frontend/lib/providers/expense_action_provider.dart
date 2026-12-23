import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/expense_split_model.dart';
import 'expense_provider.dart';
import 'refresh_provider.dart';

final expenseActionProvider = Provider<ExpenseActionController>((ref) {
  return ExpenseActionController(ref);
});

class ExpenseActionController {
  final Ref ref;

  ExpenseActionController(this.ref);

  Future<void> createExpense({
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
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }
    if (splitUsers.isEmpty) {
      throw Exception('Select at least one person');
    }

    await ref
        .read(expenseRepositoryProvider)
        .createExpenseViaApi(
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

    ref
        .read(appRefreshProvider)
        .afterExpenseCreated(
          villaId: villaId,
          currentUserId: currentUser.uid,
          paidBy: paidBy,
          splitUsers: splitUsers,
        );
  }
}
