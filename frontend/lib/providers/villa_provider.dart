import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/villa_repository.dart';
import '../services/villa_service.dart';
import 'api_provider.dart';

final villaServiceProvider = Provider<VillaService>((ref) {
  return VillaService(
    apiClient: ref.read(apiClientProvider),
  );
});

final villaRepositoryProvider = Provider<VillaRepository>((ref) {
  return VillaRepository(
    ref.read(villaServiceProvider),
  );
});
