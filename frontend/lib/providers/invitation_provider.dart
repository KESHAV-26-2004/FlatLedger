import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/invitation_model.dart';
import '../repositories/invitation_repository.dart';
import '../services/invitation_service.dart';
import 'api_provider.dart';

final invitationServiceProvider = Provider<InvitationService>((ref) {
  return InvitationService(
    apiClient: ref.read(apiClientProvider),
  );
});

final invitationRepositoryProvider = Provider<InvitationRepository>((ref) {
  return InvitationRepository(
    ref.read(invitationServiceProvider),
  );
});

final villaInvitationsProvider =
    StreamProvider.autoDispose.family<List<InvitationModel>, String>((
      ref,
      villaId,
    ) {
      return ref
          .read(invitationRepositoryProvider)
          .watchVillaInvitations(villaId);
    });
