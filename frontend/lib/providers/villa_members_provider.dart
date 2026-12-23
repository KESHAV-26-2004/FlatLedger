import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/villa_member_model.dart';
import 'active_villa_provider.dart';
import 'auth_provider.dart';
import 'membership_provider.dart';

final villaMembersByVillaIdProvider =
    StreamProvider.family<List<VillaMemberModel>, String>((ref, villaId) {
      ref.watch(sessionUidProvider);
      final membershipRepository = ref.read(membershipRepositoryProvider);
      return Stream.fromFuture(
        membershipRepository.getVillaMemberProfiles(villaId),
      );
    });

final villaMembersProvider = StreamProvider<List<VillaMemberModel>>((ref) {
  ref.watch(sessionUidProvider);
  final activeVilla = ref.watch(activeVillaProvider);
  if (activeVilla == null) {
    return Stream.value([]);
  }

  final membershipRepository = ref.read(membershipRepositoryProvider);
  return Stream.fromFuture(
    membershipRepository.getVillaMemberProfiles(activeVilla.villa.id),
  );
});
