import '../core/utils/role_permissions.dart';
import '../models/permission.dart';
import '../repositories/membership_repository.dart';

class PermissionService {
  final MembershipRepository _membershipRepository;

  PermissionService(this._membershipRepository);

  Future<bool> hasPermission({
    required String villaId,
    required String userId,
    required Permission permission,
  }) async {
    final membership = await _membershipRepository.getMembership(
      villaId: villaId,
      userId: userId,
    );

    if (membership == null || !membership.active) {
      return false;
    }

    return RolePermissions.hasPermission(membership.role, permission);
  }

  Future<void> requirePermission({
    required String villaId,
    required String userId,
    required Permission permission,
  }) async {
    final allowed = await hasPermission(
      villaId: villaId,
      userId: userId,
      permission: permission,
    );

    if (!allowed) {
      throw StateError('Permission denied: ${permission.name}');
    }
  }
}
