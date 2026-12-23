import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/obligation_repository.dart';
import '../services/obligation_service.dart';
import 'activity_provider.dart';

final obligationServiceProvider = Provider<ObligationService>((ref) {
  return ObligationService(
    activityService: ref.read(activityServiceProvider),
  );
});

final obligationRepositoryProvider = Provider<ObligationRepository>((ref) {
  return ObligationRepository(
    ref.read(obligationServiceProvider),
  );
});
