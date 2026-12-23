import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'join_request_provider.dart';
import 'user_join_requests_provider.dart';

final joinActionProvider = Provider<JoinActionController>((ref) {
  return JoinActionController(ref);
});

class JoinActionController {
  final Ref ref;

  JoinActionController(this.ref);

  Future<void> joinVilla(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('Please log in first.');
    }

    await ref.read(joinRequestRepositoryProvider).joinWithToken(token);
    ref.invalidate(userJoinRequestsProvider);
  }
}
