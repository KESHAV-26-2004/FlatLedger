import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/balance_model.dart';
import '../services/balance_service.dart';
import '../repositories/balance_repository.dart';
import 'auth_provider.dart';
import 'obligation_provider.dart';


final balanceServiceProvider =
Provider<BalanceService>((ref) {
  return BalanceService();
});


final balanceRepositoryProvider =
Provider<BalanceRepository>((ref) {

  return BalanceRepository(
    obligationRepository:
    ref.read(
      obligationRepositoryProvider,
    ),
    balanceService:
    ref.read(
      balanceServiceProvider,
    ),
  );
});


final villaBalanceProvider =
StreamProvider.family<
    VillaBalanceSummary,
    String
>((ref, villaId) {
  final authUser = ref.watch(sessionUidProvider);
  final user = authUser ?? FirebaseAuth.instance.currentUser?.uid;

  if (user == null) {
    throw Exception(
      "User not logged in",
    );
  }

  final repository =
  ref.read(
    balanceRepositoryProvider,
  );

  return repository.watchVillaBalance(
    villaId: villaId,
    userId: user,
  );
});