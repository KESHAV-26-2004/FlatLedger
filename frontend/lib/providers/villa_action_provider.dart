import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/role.dart';
import '../models/user_villa_model.dart';
import '../models/villa_model.dart';
import 'active_villa_provider.dart';
import 'user_villas_provider.dart';
import 'villa_provider.dart';

final villaActionProvider = Provider<VillaActionController>((ref) {
  return VillaActionController(ref);
});

class VillaActionController {
  final Ref ref;

  VillaActionController(this.ref);

  Future<void> createVilla({
    required String name,
    required String address,
    required String userId,
    String? imageUrl,
  }) async {
    final now = DateTime.now();
    final tempVilla = VillaModel(
      id: '',
      name: name,
      address: address,
      ownerId: userId,
      imageUrl: imageUrl,
      createdAt: now,
      updatedAt: now,
    );

    await ref.read(villaRepositoryProvider).createVilla(tempVilla);
    ref.invalidate(userVillasProvider);
  }

  Future<void> updateVillaName({required String newName}) async {
    final activeVilla = ref.read(activeVillaProvider);
    if (activeVilla == null) {
      throw Exception('No active villa selected.');
    }
    if (activeVilla.role != VillaRole.owner) {
      throw Exception('Only the villa owner can change the villa name.');
    }

    final trimmedName = newName.trim();
    if (trimmedName.isEmpty) {
      throw Exception('Villa name cannot be empty.');
    }

    await ref
        .read(villaRepositoryProvider)
        .updateVillaName(
          villaId: activeVilla.villa.id,
          name: trimmedName,
        );

    final updatedVilla = activeVilla.villa.copyWith(
      name: trimmedName,
      updatedAt: DateTime.now(),
    );

    ref
        .read(activeVillaProvider.notifier)
        .selectVilla(
          UserVillaModel(
            villa: updatedVilla,
            role: activeVilla.role,
            memberCount: activeVilla.memberCount,
          ),
        );

    ref.invalidate(userVillasProvider);
  }

  Future<void> updateVillaIcon({required String imageUrl}) async {
    final activeVilla = ref.read(activeVillaProvider);
    if (activeVilla == null) {
      throw Exception('No active villa selected.');
    }
    if (activeVilla.role != VillaRole.owner) {
      throw Exception('Only the villa owner can change the villa icon.');
    }

    await ref
        .read(villaRepositoryProvider)
        .updateVillaIcon(
          villaId: activeVilla.villa.id,
          imageUrl: imageUrl,
        );

    final updatedVilla = activeVilla.villa.copyWith(
      imageUrl: imageUrl,
      updatedAt: DateTime.now(),
    );

    ref
        .read(activeVillaProvider.notifier)
        .selectVilla(
          UserVillaModel(
            villa: updatedVilla,
            role: activeVilla.role,
            memberCount: activeVilla.memberCount,
          ),
        );

    ref.invalidate(userVillasProvider);
  }

  Future<bool> requestVillaDeletion() async {
    final activeVilla = ref.read(activeVillaProvider);
    if (activeVilla == null) {
      throw Exception('No active villa selected.');
    }
    final res = await ref
        .read(villaRepositoryProvider)
        .requestVillaDeletion(activeVilla.villa.id);

    final deleted = res['deleted'] == true;
    if (deleted) {
      ref.read(activeVillaProvider.notifier).clearVilla();
      ref.invalidate(userVillasProvider);
      return true;
    }

    final rawReq = res['deletionRequest'];
    if (rawReq is Map<String, dynamic>) {
      final updatedVilla = activeVilla.villa.copyWith(
        deletionRequest: VillaDeletionRequest.fromMap(rawReq),
      );
      ref.read(activeVillaProvider.notifier).selectVilla(
            UserVillaModel(
              villa: updatedVilla,
              role: activeVilla.role,
              memberCount: activeVilla.memberCount,
            ),
          );
    }
    ref.invalidate(userVillasProvider);
    return false;
  }

  Future<bool> respondVillaDeletion(String action) async {
    final activeVilla = ref.read(activeVillaProvider);
    if (activeVilla == null) {
      throw Exception('No active villa selected.');
    }
    final res = await ref.read(villaRepositoryProvider).respondVillaDeletion(
          villaId: activeVilla.villa.id,
          action: action,
        );

    final deleted = res['deleted'] == true;
    if (deleted) {
      ref.read(activeVillaProvider.notifier).clearVilla();
      ref.invalidate(userVillasProvider);
      return true;
    }

    final rawReq = res['deletionRequest'];
    final updatedVilla = rawReq is Map<String, dynamic>
        ? activeVilla.villa.copyWith(
            deletionRequest: VillaDeletionRequest.fromMap(rawReq),
          )
        : activeVilla.villa.copyWith(clearDeletionRequest: true);

    ref.read(activeVillaProvider.notifier).selectVilla(
          UserVillaModel(
            villa: updatedVilla,
            role: activeVilla.role,
            memberCount: activeVilla.memberCount,
          ),
        );
    ref.invalidate(userVillasProvider);
    return false;
  }

  Future<void> cancelVillaDeletion() async {
    final activeVilla = ref.read(activeVillaProvider);
    if (activeVilla == null) {
      throw Exception('No active villa selected.');
    }
    await ref
        .read(villaRepositoryProvider)
        .cancelVillaDeletion(activeVilla.villa.id);

    final updatedVilla = activeVilla.villa.copyWith(clearDeletionRequest: true);
    ref.read(activeVillaProvider.notifier).selectVilla(
          UserVillaModel(
            villa: updatedVilla,
            role: activeVilla.role,
            memberCount: activeVilla.memberCount,
          ),
        );
    ref.invalidate(userVillasProvider);
  }

  Future<void> confirmVillaDeletion() async {
    final activeVilla = ref.read(activeVillaProvider);
    if (activeVilla == null) {
      throw Exception('No active villa selected.');
    }
    await ref
        .read(villaRepositoryProvider)
        .confirmVillaDeletion(activeVilla.villa.id);

    ref.read(activeVillaProvider.notifier).clearVilla();
    ref.invalidate(userVillasProvider);
  }
}
