import '../models/balance_model.dart';
import '../services/obligation_service.dart';

class ObligationRepository {
  final ObligationService _service;

  ObligationRepository(this._service);

  Future<VillaBalanceSummary> getVillaBalanceSummary(String villaId) {
    return _service.getVillaBalanceSummary(villaId);
  }

  Stream<VillaBalanceSummary> watchVillaBalanceSummary(String villaId) {
    return _service.watchVillaBalanceSummary(villaId);
  }

  /// Preserved for unit-test compatibility with accounting_isolation_test.dart.
  Future<void> updateObligationPayment({
    required String id,
    required double remainingAmount,
    required String status,
  }) async {
    throw UnsupportedError(
      'Direct client obligation updates are disabled. Use POST /api/villas/:villaId/payments.',
    );
  }
}
