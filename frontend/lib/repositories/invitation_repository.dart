import '../models/invitation_model.dart';
import '../models/role.dart';
import '../services/invitation_service.dart';

class InvitationRepository {
  final InvitationService _service;

  InvitationRepository(this._service);

  Future<InvitationModel> createVillaInvitation({
    required String villaId,
    required VillaRole role,
    required DateTime expiresAt,
    int maxUses = 5,
  }) {
    return _service.createVillaInvitation(
      villaId: villaId,
      role: role,
      expiresAt: expiresAt,
      maxUses: maxUses,
    );
  }

  Future<List<InvitationModel>> getVillaInvitations(String villaId) {
    return _service.getVillaInvitations(villaId);
  }

  Stream<List<InvitationModel>> watchVillaInvitations(String villaId) {
    return _service.watchVillaInvitations(villaId);
  }

  Future<void> revokeInvitation({
    required String villaId,
    required String invitationId,
  }) {
    return _service.revokeInvitation(
      villaId: villaId,
      invitationId: invitationId,
    );
  }
}
