import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/join_request_model.dart';
import 'join_request_provider.dart';

final userJoinRequestsProvider = StreamProvider<List<JoinRequestModel>>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    return Stream.value([]);
  }

  return ref.read(joinRequestRepositoryProvider).watchUserJoinRequests();
});
