import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/invitation_model.dart';
import '../models/role.dart';
import '../repositories/invitation_repository.dart';
import 'invitation_provider.dart';
import '../core/utils/invite_code_generator.dart';


final invitationActionProvider =
Provider<InvitationActionController>((ref){


  return InvitationActionController(
    ref,
  );


});




class InvitationActionController {


  final Ref ref;


  InvitationActionController(
      this.ref,
      );



  Future<String> createInvitation({

    required String villaId,

    required String userId,

    required VillaRole role,

    required DateTime expiresAt,

  }) async {



    final token =
    InviteCodeGenerator.generate();



    final invitation =
    InvitationModel(

      id: '',

      villaId: villaId,

      createdBy: userId,

      token: token,

      role: role,

      status: InvitationStatus.pending,

      maxUses: 5,

      usedCount: 0,

      createdAt: DateTime.now(),

      expiresAt: expiresAt,

    );



    await ref
        .read(invitationRepositoryProvider)
        .createInvitation(
      invitation,
    );



    return token;

  }

}