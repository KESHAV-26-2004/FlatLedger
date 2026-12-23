import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/join_request_repository.dart';
import '../services/join_request_service.dart';
import 'api_provider.dart';
import 'auth_provider.dart';

final joinRequestServiceProvider = Provider<JoinRequestService>((ref) {
  return JoinRequestService(
    apiClient: ref.read(apiClientProvider),
    userService: ref.read(userServiceProvider),
  );
});

final joinRequestRepositoryProvider = Provider<JoinRequestRepository>((ref) {
  return JoinRequestRepository(
    ref.read(joinRequestServiceProvider),
  );
});
