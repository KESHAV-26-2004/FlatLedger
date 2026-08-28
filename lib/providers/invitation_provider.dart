import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/invitation_service.dart';
import '../repositories/invitation_repository.dart';
import '../models/invitation_model.dart';



final invitationServiceProvider =
Provider<InvitationService>((ref){

  return InvitationService();

});



final invitationRepositoryProvider =
Provider<InvitationRepository>((ref){

  return InvitationRepository(
    ref.read(
      invitationServiceProvider,
    ),
  );

});



final villaInvitationsProvider =
FutureProvider.family<List<InvitationModel>, String>(
        (ref, villaId) async {


      return ref
          .read(invitationRepositoryProvider)
          .getVillaInvitations(
        villaId,
      );


    });