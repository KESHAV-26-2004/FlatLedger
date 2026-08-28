import '../models/invitation_model.dart';
import '../services/invitation_service.dart';



class InvitationRepository {


  final InvitationService _service;


  InvitationRepository(
      this._service,
      );



  Future<String> createInvitation(
      InvitationModel invitation,
      ){

    return _service.createInvitation(
      invitation,
    );

  }



  Future<InvitationModel?> getInvitationByToken(
      String token,
      ){

    return _service.getInvitationByToken(
      token,
    );

  }



  Future<void> updateInvitation(
      String id,
      Map<String,dynamic> data,
      ){

    return _service.updateInvitation(
      id,
      data,
    );

  }

  Future<List<InvitationModel>> getVillaInvitations(
      String villaId,
      ){

    return _service.getVillaInvitations(
      villaId,
    );

  }

  Future<InvitationModel?> getInvitationById(
      String id,
      ) async {

    return _service.getInvitationById(id);

  }

}