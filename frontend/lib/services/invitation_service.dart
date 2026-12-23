import '../models/invitation_model.dart';
import '../models/role.dart';
import 'api_client.dart';

class InvitationService {
  final ApiClient _api;

  InvitationService({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  Future<InvitationModel> createVillaInvitation({
    required String villaId,
    required VillaRole role,
    required DateTime expiresAt,
    int maxUses = 5,
  }) async {
    final res = await _api.post(
      '/villas/$villaId/invitations',
      body: {
        'role': role.name,
        'maxUses': maxUses,
        'expiresAt': expiresAt.toUtc().toIso8601String(),
      },
    );
    final raw = res['invitation'] as Map<String, dynamic>;
    return InvitationModel.fromMap(raw, raw['id'] as String? ?? '');
  }

  Future<List<InvitationModel>> getVillaInvitations(String villaId) async {
    final res = await _api.get('/villas/$villaId/invitations');
    final list = res['invitations'];
    if (list is! List) return [];

    return list
        .whereType<Map<String, dynamic>>()
        .map((raw) => InvitationModel.fromMap(raw, raw['id'] as String? ?? ''))
        .toList();
  }

  Stream<List<InvitationModel>> watchVillaInvitations(String villaId) {
    return Stream.fromFuture(getVillaInvitations(villaId));
  }

  Future<void> revokeInvitation({
    required String villaId,
    required String invitationId,
  }) async {
    await _api.delete('/villas/$villaId/invitations/$invitationId');
  }
}
