import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/expense_revoke_service.dart';
import 'auth_provider.dart';
import 'activity_provider.dart';
import 'expense_provider.dart';
import 'obligation_provider.dart';
import 'refresh_provider.dart';

final expenseRevokeProvider =
Provider<ExpenseRevokeService>((ref){

  return ExpenseRevokeService(

    expenseRepository:
    ref.read(
      expenseRepositoryProvider,
    ),

    obligationRepository:
    ref.read(
      obligationRepositoryProvider,
    ),

    activityRepository:
    ref.read(
      activityRepositoryProvider,
    ),

    userRepository:
    ref.read(
      userRepositoryProvider,
    ),

    appRefresh:
    ref.read(
      appRefreshProvider,
    ),

  );

});