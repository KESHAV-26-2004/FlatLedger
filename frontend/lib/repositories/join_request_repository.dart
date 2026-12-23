import '../models/join_request_model.dart';
import '../services/join_request_service.dart';

class JoinRequestRepository {
  final JoinRequestService _service;

  JoinRequestRepository(this._service);

  Future<JoinRequestModel> joinWithToken(String token) {
    return _service.joinWithToken(token);
  }

  Future<List<JoinRequestModel>> getVillaJoinRequests(String villaId) {
    return _service.getVillaJoinRequests(villaId);
  }

  Future<void> acceptJoinRequest({
    required String villaId,
    required String requestId,
  }) {
    return _service.acceptJoinRequest(
      villaId: villaId,
      requestId: requestId,
    );
  }

  Future<void> rejectJoinRequest({
    required String villaId,
    required String requestId,
  }) {
    return _service.rejectJoinRequest(
      villaId: villaId,
      requestId: requestId,
    );
  }

  Future<void> cancelJoinRequest(String requestId) {
    return _service.cancelJoinRequest(requestId);
  }

  Stream<List<JoinRequestModel>> watchVillaJoinRequests(String villaId) {
    return _service.watchVillaJoinRequests(villaId);
  }

  Stream<List<JoinRequestModel>> watchUserJoinRequests() {
    return _service.watchUserJoinRequests();
  }
}
