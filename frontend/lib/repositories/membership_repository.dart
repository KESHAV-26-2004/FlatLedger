import '../models/membership_model.dart';
import '../models/villa_member_model.dart';
import '../services/membership_service.dart';

class MembershipRepository {
  final MembershipService _service;

  MembershipRepository(this._service);

  Future<List<MembershipModel>> getUserMemberships(String userId) {
    return _service.getUserMemberships(userId);
  }

  Future<List<VillaMemberModel>> getVillaMemberProfiles(String villaId) {
    return _service.getVillaMemberProfiles(villaId);
  }

  Future<List<MembershipModel>> getVillaMembers(String villaId) {
    return _service.getVillaMembers(villaId);
  }

  Future<void> removeMember({
    required String villaId,
    required String membershipId,
  }) {
    return _service.removeMember(
      villaId: villaId,
      membershipId: membershipId,
    );
  }

  Future<void> changeMemberRole({
    required String villaId,
    required String membershipId,
    required String role,
  }) {
    return _service.changeMemberRole(
      villaId: villaId,
      membershipId: membershipId,
      role: role,
    );
  }

  Future<MembershipModel?> getMembership({
    required String villaId,
    required String userId,
  }) {
    return _service.getMembership(
      villaId: villaId,
      userId: userId,
    );
  }

  Stream<List<MembershipModel>> watchUserMemberships(String userId) {
    return _service.watchUserMemberships(userId);
  }

  Stream<List<MembershipModel>> watchVillaMembers(String villaId) {
    return _service.watchVillaMembers(villaId);
  }
}
