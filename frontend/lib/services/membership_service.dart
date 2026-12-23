import '../models/membership_model.dart';
import '../models/user_model.dart';
import '../models/villa_member_model.dart';
import 'api_client.dart';
import 'user_service.dart';

class MembershipService {
  final ApiClient _api;
  final UserService? _userService;

  MembershipService({ApiClient? apiClient, UserService? userService})
      : _api = apiClient ?? ApiClient(),
        _userService = userService;

  Future<List<VillaMemberModel>> getVillaMemberProfiles(String villaId) async {
    final res = await _api.get('/villas/$villaId/members');
    final rawMembers = res['members'];
    if (rawMembers is! List) return [];

    final members = rawMembers.whereType<Map<String, dynamic>>().map((entry) {
      final rawMembership = entry['membership'] as Map<String, dynamic>;
      final rawUser = entry['user'] as Map<String, dynamic>;
      return VillaMemberModel(
        membership: MembershipModel.fromMap(
          rawMembership,
          rawMembership['id'] as String? ?? '',
        ),
        user: UserModel.fromMap(
          rawUser,
          rawUser['id'] as String? ?? '',
        ),
      );
    }).toList();

    _userService?.seedProfiles(members.map((m) => m.user));
    return members;
  }

  Future<List<MembershipModel>> getVillaMembers(String villaId) async {
    final items = await getVillaMemberProfiles(villaId);
    return items.map((e) => e.membership).toList();
  }

  Future<List<MembershipModel>> getUserMemberships(String userId) async {
    final res = await _api.get('/villas');
    final list = res['villas'];
    if (list is! List) return [];

    return list.whereType<Map<String, dynamic>>().map((item) {
      final rawVilla = item['villa'] as Map<String, dynamic>;
      return MembershipModel.fromMap({
        'userId': userId,
        'villaId': rawVilla['id'] ?? '',
        'role': item['role'] ?? 'member',
        'active': true,
      }, item['membershipId'] as String? ?? '');
    }).toList();
  }

  Future<MembershipModel?> getMembership({
    required String villaId,
    required String userId,
  }) async {
    final members = await getVillaMembers(villaId);
    for (final m in members) {
      if (m.userId == userId && m.active) return m;
    }
    return null;
  }

  Future<void> removeMember({
    required String villaId,
    required String membershipId,
  }) async {
    await _api.delete('/villas/$villaId/members/$membershipId');
  }

  Future<void> changeMemberRole({
    required String villaId,
    required String membershipId,
    required String role,
  }) async {
    await _api.patch(
      '/villas/$villaId/members/$membershipId/role',
      body: {'role': role},
    );
  }

  Stream<List<MembershipModel>> watchUserMemberships(String userId) {
    return Stream.fromFuture(getUserMemberships(userId));
  }

  Stream<List<MembershipModel>> watchVillaMembers(String villaId) {
    return Stream.fromFuture(getVillaMembers(villaId));
  }
}
