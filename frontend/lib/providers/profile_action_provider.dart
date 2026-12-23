import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'active_villa_provider.dart';
import 'auth_provider.dart';
import 'current_user_provider.dart';
import 'refresh_provider.dart';
import 'user_villas_provider.dart';
import 'villa_members_provider.dart';


final profileActionProvider =
Provider<ProfileActionController>((ref) {

  return ProfileActionController(ref);

});


class ProfileActionController {

  final Ref ref;

  ProfileActionController(this.ref);


  Future<void> updateName(
      String name, {
      String? photoUrl,
      bool updatePhotoUrl = false,
      }) async {

    final user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception(
        "User not logged in",
      );
    }

    final trimmedName =
    name.trim();

    if (trimmedName.isEmpty) {
      throw Exception(
        "Name cannot be empty",
      );
    }

    await ref
        .read(userRepositoryProvider)
        .updateUserProfile(
      uid: user.uid,
      name: trimmedName,
      photoUrl: photoUrl,
      updatePhotoUrl: updatePhotoUrl,
    );

    ref.invalidate(currentUserProvider);
    ref.invalidate(userByIdProvider(user.uid));
    ref.invalidate(villaMembersProvider);
    ref.invalidate(villaMembersByVillaIdProvider);
    ref.invalidate(userVillasProvider);
    final activeVilla = ref.read(activeVillaProvider);
    if (activeVilla != null) {
      ref.read(appRefreshProvider).refreshVilla(activeVilla.villa.id);
    }
  }

  Future<void> deleteAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception("User not logged in");
    }

    await ref.read(userRepositoryProvider).deleteAccount();
    await ref.read(authControllerProvider).clearSessionState(uid: user.uid);
    await FirebaseAuth.instance.signOut();
  }
}