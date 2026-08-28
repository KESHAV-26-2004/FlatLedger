import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../services/expense_service.dart';
import '../repositories/expense_repository.dart';



final expenseServiceProvider =
Provider<ExpenseService>((ref){

  return ExpenseService();

});



final expenseRepositoryProvider =
Provider<ExpenseRepository>((ref){

  return ExpenseRepository(
    ref.read(expenseServiceProvider),
  );

});