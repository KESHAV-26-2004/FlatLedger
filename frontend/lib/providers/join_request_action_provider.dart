import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/join_request_model.dart';
import 'join_request_provider.dart';
import 'refresh_provider.dart';
import 'user_join_requests_provider.dart';
import 'villa_join_requests_provider.dart';

final joinRequestActionProvider = Provider<JoinRequestActionController>((ref) {
  return JoinRequestActionController(ref);
});

class JoinRequestActionController {
  final Ref ref;

  JoinRequestActionController(this.ref);

  Future<void> acceptRequest(JoinRequestModel request) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    await ref
        .read(joinRequestRepositoryProvider)
        .acceptJoinRequest(
          villaId: request.villaId,
          requestId: request.id,
        );

    ref.read(appRefreshProvider).afterMemberAccepted(villaId: request.villaId);
  }

  Future<void> rejectRequest(JoinRequestModel request) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    await ref
        .read(joinRequestRepositoryProvider)
        .rejectJoinRequest(
          villaId: request.villaId,
          requestId: request.id,
        );

    ref.invalidate(villaJoinRequestsProvider);
  }

  Future<void> cancelMyRequest(String requestId) async {
    await ref.read(joinRequestRepositoryProvider).cancelJoinRequest(requestId);
    ref.invalidate(userJoinRequestsProvider);
  }
}
