import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import 'auth_provider.dart';



final currentUserProvider =
FutureProvider<UserModel?>((ref) async {


  final firebaseUser =
      FirebaseAuth.instance.currentUser;


  if(firebaseUser == null){

    return null;

  }


  return ref
      .read(userRepositoryProvider)
      .getUserProfile(
    firebaseUser.uid,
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