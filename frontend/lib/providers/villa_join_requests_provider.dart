import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/join_request_model.dart';
import 'active_villa_provider.dart';
import 'join_request_provider.dart';



final villaJoinRequestsProvider =
StreamProvider<List<JoinRequestModel>>((ref) {

  final villa = ref.watch(activeVillaProvider);

  if (villa == null) {
    return Stream.value([]);
  }

  return ref
      .read(joinRequestRepositoryProvider)
      .watchVillaJoinRequests(
    villa.villa.id,
  );
});