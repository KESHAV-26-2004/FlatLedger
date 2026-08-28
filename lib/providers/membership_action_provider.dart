import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'membership_provider.dart';
import 'refresh_provider.dart';


final membershipActionProvider =
Provider<MembershipActionController>((ref) {

  return MembershipActionController(ref);

});


class MembershipActionController {

  final Ref ref;


  MembershipActionController(
      this.ref,
      );


  Future<void> removeMember({

    required String membershipId,

    required String villaId,

  }) async {

    await ref
        .read(membershipRepositoryProvider)
        .removeMember(
      membershipId,
    );


    ref
        .read(appRefreshProvider)
        .afterMemberRemoved(
      villaId: villaId,
    );

  }

}