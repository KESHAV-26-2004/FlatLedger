import '../models/join_request_model.dart';
import '../models/user_model.dart';
import 'api_client.dart';
import 'user_service.dart';

class JoinRequestService {
  final ApiClient _api;
  final UserService? _userService;

  JoinRequestService({ApiClient? apiClient, UserService? userService})
      : _api = apiClient ?? ApiClient(),
        _userService = userService;

  Future<JoinRequestModel> joinWithToken(String token) async {
    final res = await _api.post(
      '/invitations/join',
      body: {'token': token},
    );
    final raw = res['joinRequest'] as Map<String, dynamic>;
    return JoinRequestModel.fromMap(raw, raw['id'] as String? ?? '');
  }

  Future<List<JoinRequestModel>> getVillaJoinRequests(String villaId) async {
    final res = await _api.get('/villas/$villaId/join-requests');
    final list = res['joinRequests'];
    if (list is! List) return [];

    final seededUsers = <UserModel>[];
    final requests = <JoinRequestModel>[];

    for (final entry in list.whereType<Map<String, dynamic>>()) {
      final raw = (entry['request'] as Map<String, dynamic>?) ?? entry;
      final rawUser = entry['user'];
      if (rawUser is Map<String, dynamic>) {
        final uid = rawUser['id'] as String? ?? raw['userId'] as String? ?? '';
        if (uid.isNotEmpty) {
          seededUsers.add(UserModel.fromMap(rawUser, uid));
        }
      }
      requests.add(JoinRequestModel.fromMap(raw, raw['id'] as String? ?? ''));
    }

    if (seededUsers.isNotEmpty) {
      _userService?.seedProfiles(seededUsers);
    }
    return requests;
  }

  Future<void> acceptJoinRequest({
    required String villaId,
    required String requestId,
  }) async {
    await _api.post('/villas/$villaId/join-requests/$requestId/accept');
  }

  Future<void> rejectJoinRequest({
    required String villaId,
    required String requestId,
  }) async {
    await _api.post('/villas/$villaId/join-requests/$requestId/reject');
  }

  Future<void> cancelJoinRequest(String requestId) async {
    await _api.post('/me/join-requests/$requestId/cancel');
  }

  Stream<List<JoinRequestModel>> watchVillaJoinRequests(String villaId) {
    return Stream.fromFuture(getVillaJoinRequests(villaId));
  }

  Stream<List<JoinRequestModel>> watchUserJoinRequests() {
    return Stream.fromFuture(() async {
      final res = await _api.get('/me/join-requests');
      final list = res['joinRequests'];
      if (list is! List) return <JoinRequestModel>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map((raw) => JoinRequestModel.fromMap(raw, raw['id'] as String? ?? ''))
          .toList();
    }());
  }
}
