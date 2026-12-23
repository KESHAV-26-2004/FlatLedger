import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/membership_model.dart';
import '../repositories/membership_repository.dart';
import '../services/membership_service.dart';
import 'api_provider.dart';
import 'auth_provider.dart';

final membershipServiceProvider = Provider<MembershipService>((ref) {
  return MembershipService(
    apiClient: ref.read(apiClientProvider),
    userService: ref.read(userServiceProvider),
  );
});

final membershipRepositoryProvider = Provider<MembershipRepository>((ref) {
  return MembershipRepository(
    ref.read(membershipServiceProvider),
  );
});

final userMembershipProvider =
    StreamProvider.family<List<MembershipModel>, String>((ref, userId) {
      return ref
          .read(membershipRepositoryProvider)
          .watchUserMemberships(userId);
    });
