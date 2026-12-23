import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import 'auth_provider.dart';



final currentUserProvider =
FutureProvider<UserModel?>((ref) async {
  final authUser =
      ref.watch(sessionUidProvider) ??
      FirebaseAuth.instance.currentUser?.uid;

  if (authUser == null) {
    return null;
  }

  return ref
      .read(userRepositoryProvider)
      .getUserProfile(
    authUser,
  );
});

final userByIdProvider =
FutureProvider.family<UserModel?, String>((ref, userId) async {


  return ref
      .read(userRepositoryProvider)
      .getUserProfile(
    userId,
  );


});