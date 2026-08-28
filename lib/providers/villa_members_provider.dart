import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/villa_member_model.dart';

import 'active_villa_provider.dart';
import 'membership_provider.dart';
import 'auth_provider.dart';


final villaMembersProvider =
StreamProvider<List<VillaMemberModel>>((ref) {

  final activeVilla =
  ref.watch(activeVillaProvider);

  if (activeVilla == null) {
    return Stream.value([]);
  }

  final membershipRepository =
  ref.read(membershipRepositoryProvider);

  final userRepository =
  ref.read(userRepositoryProvider);

  return membershipRepository
      .watchVillaMembers(
    activeVilla.villa.id,
  )
      .asyncMap((memberships) async {

    final List<VillaMemberModel> result = [];

    for (final membership in memberships) {

      final user =
      await userRepository.getUserProfile(
        membership.userId,
      );

      if (user != null) {

        result.add(
          VillaMemberModel(
            membership: membership,
            user: user,
          ),
        );

      }
    }

    return result;
  });
});