import '../models/join_request_model.dart';
import '../services/join_request_service.dart';
import '../models/membership_model.dart';
import '../models/invitation_model.dart';

class JoinRequestRepository {


  final JoinRequestService _service;

  JoinRequestRepository(
      this._service,
      );

  Future<void> createJoinRequest(
      JoinRequestModel request,
      ){

    return _service.createJoinRequest(
      request,
    );

  }


  Future<List<JoinRequestModel>> getVillaJoinRequests(
      String villaId,
      ){

    return _service.getVillaJoinRequests(
      villaId,
    );

  }


  Future<void> updateJoinRequest(
      JoinRequestModel request,
      ){

    return _service.updateJoinRequest(
      request,
    );

  }

  Future<void> acceptJoinRequest({
    required JoinRequestModel request,
    required MembershipModel membership,
    required InvitationModel invitation,
    required String respondedBy,
    required DateTime respondedAt,
  }) async {

    await _service.acceptJoinRequest(
      request: request,
      membership: membership,
      invitation: invitation,
      respondedBy: respondedBy,
      respondedAt: respondedAt,
    );
  }

  Stream<List<JoinRequestModel>> watchVillaJoinRequests(
      String villaId,
      ) {

    return _service.watchVillaJoinRequests(
      villaId,
    );
  }

  Stream<List<JoinRequestModel>> watchUserJoinRequests(
      String userId,
      ) {

    return _service.watchUserJoinRequests(
      userId,
    );
  }

  Future<bool> hasPendingJoinRequest({
    required String villaId,
    required String userId,
  }) {

    return _service.hasPendingJoinRequest(
      villaId: villaId,
      userId: userId,
    );

  }

}