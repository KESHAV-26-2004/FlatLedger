import '../models/balance_model.dart';
import '../repositories/obligation_repository.dart';
import '../services/balance_service.dart';

class BalanceRepository {
  final ObligationRepository _obligationRepository;
  // Kept for compatibility with existing provider wiring.
  // ignore: unused_field
  final BalanceService _balanceService;

  BalanceRepository({
    required ObligationRepository obligationRepository,
    required BalanceService balanceService,
  }) : _obligationRepository = obligationRepository,
       _balanceService = balanceService;

  Future<VillaBalanceSummary> getVillaBalance({
    required String villaId,
    required String userId,
  }) {
    return _obligationRepository.getVillaBalanceSummary(villaId);
  }

  Stream<VillaBalanceSummary> watchVillaBalance({
    required String villaId,
    required String userId,
  }) {
    return _obligationRepository.watchVillaBalanceSummary(villaId);
  }
}
