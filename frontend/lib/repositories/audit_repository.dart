import '../models/audit_model.dart';

/// Audit logs are recorded server-side inside backend transactions.
class AuditRepository {
  AuditRepository();

  Future<void> create(AuditModel audit) async {}

  Stream<List<AuditModel>> watchAuditLogs({
    required String villaId,
    int limit = 50,
  }) {
    return Stream.value(const []);
  }

  Future<List<AuditModel>> getRecentAuditLogs({
    required String villaId,
    int limit = 50,
  }) async {
    return const [];
  }

  Future<void> createBatch(List<AuditModel> logs) async {}
}
