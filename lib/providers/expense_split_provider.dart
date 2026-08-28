import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/expense_split_model.dart';
import '../services/expense_split_service.dart';
import '../repositories/expense_split_repository.dart';



final expenseSplitServiceProvider =
Provider<ExpenseSplitService>((ref){

  return ExpenseSplitService();

});



final expenseSplitRepositoryProvider =
Provider<ExpenseSplitRepository>((ref){

  return ExpenseSplitRepository(
    ref.read(
      expenseSplitServiceProvider,
    ),
  );

});

final expenseSplitsProvider =
FutureProvider.family<List<ExpenseSplitModel>, String>(
        (ref, expenseId) async {

      return ref
          .read(expenseSplitRepositoryProvider)
          .getExpenseSplits(
        expenseId,
      );

    });