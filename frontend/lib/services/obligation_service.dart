import '../models/balance_model.dart';
import 'activity_service.dart';
import 'api_client.dart';

/// Backend-backed ObligationService.
/// Obligation reads/writes & mutual offsetting now run inside backend transactions.
class ObligationService {
  final ActivityService _activityService;

  ObligationService({ActivityService? activityService})
      : _activityService = activityService ?? ActivityService();

  Future<VillaBalanceSummary> getVillaBalanceSummary(String villaId) async {
    final home = await _activityService.getVillaHome(villaId);
    return home.balanceSummary;
  }

  Stream<VillaBalanceSummary> watchVillaBalanceSummary(String villaId) async* {
    final cached = await _activityService.getCachedVillaHome(villaId);
    if (cached != null) {
      yield cached.balanceSummary;
    }
    try {
      final live = await _activityService.getVillaHome(villaId);
      yield live.balanceSummary;
    } catch (e) {
      if (cached == null) rethrow;
      _activityService.markHomeRefreshFailed(
        villaId,
        isOffline: e is ApiException && e.isOffline,
      );
    }
    yield* _activityService.homeStream
        .where((entry) => entry.key == villaId)
        .map((entry) => entry.value.balanceSummary);
  }
}
