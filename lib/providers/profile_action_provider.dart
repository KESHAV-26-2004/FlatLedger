import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'auth_provider.dart';
import 'current_user_provider.dart';


final profileActionProvider =
Provider<ProfileActionController>((ref) {

  return ProfileActionController(ref);

});


class ProfileActionController {

  final Ref ref;

  ProfileActionController(this.ref);


  Future<void> updateName(
      String name,
      ) async {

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
    );

    ref.invalidate(
      currentUserProvider,
    );
  }
}