import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'membership_provider.dart';
import 'refresh_provider.dart';

final membershipActionProvider = Provider<MembershipActionController>((ref) {
  return MembershipActionController(ref);
});

class MembershipActionController {
  final Ref ref;

  MembershipActionController(this.ref);

  Future<void> removeMember({
    required String membershipId,
    required String villaId,
  }) async {
    await ref
        .read(membershipRepositoryProvider)
        .removeMember(
          villaId: villaId,
          membershipId: membershipId,
        );

    ref.read(appRefreshProvider).afterMemberRemoved(villaId: villaId);
  }

  Future<void> changeMemberRole({
    required String membershipId,
    required String villaId,
    required String role,
  }) async {
    await ref.read(membershipRepositoryProvider).changeMemberRole(
          villaId: villaId,
          membershipId: membershipId,
          role: role,
        );

    ref.read(appRefreshProvider).afterMemberRoleChanged(villaId: villaId);
  }
}
