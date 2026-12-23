import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/role.dart';
import 'invitation_provider.dart';

final invitationActionProvider = Provider<InvitationActionController>((ref) {
  return InvitationActionController(ref);
});

class InvitationActionController {
  final Ref ref;

  InvitationActionController(this.ref);

  Future<String> createInvitation({
    required String villaId,
    required String userId,
    required VillaRole role,
    required DateTime expiresAt,
  }) async {
    final invitation = await ref
        .read(invitationRepositoryProvider)
        .createVillaInvitation(
          villaId: villaId,
          role: role,
          expiresAt: expiresAt,
          maxUses: 5,
        );

    ref.invalidate(villaInvitationsProvider(villaId));
    return invitation.token;
  }

  Future<void> revokeInvitation({
    required String villaId,
    required String invitationId,
  }) async {
    await ref.read(invitationRepositoryProvider).revokeInvitation(
          villaId: villaId,
          invitationId: invitationId,
        );
    ref.invalidate(villaInvitationsProvider(villaId));
  }
}
