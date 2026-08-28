import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';
import '../repositories/auth_repository.dart';
import '../repositories/user_repository.dart';
import '../models/user_model.dart';
import '../core/utils/app_logger.dart';
import '../services/user_service.dart';
import '../providers/current_user_provider.dart';
import '../providers/user_villas_provider.dart';
import '../providers/active_villa_provider.dart';


final authServiceProvider =
Provider<AuthService>((ref){

  return AuthService();

});



final authRepositoryProvider =
Provider<AuthRepository>((ref){

  return AuthRepository(
    ref.read(authServiceProvider),
  );

});

final userServiceProvider =
Provider<UserService>((ref){

  return UserService();

});

final userRepositoryProvider =
Provider<UserRepository>((ref){

  return UserRepository(
    ref.read(userServiceProvider),
  );

});


final authStateProvider =
StreamProvider<User?>((ref){

  return ref
      .watch(authRepositoryProvider)
      .authStateChanges;

});



final authControllerProvider =
Provider<AuthController>((ref){

  return AuthController(
    ref,
  );

});




class AuthController {


  final Ref ref;


  AuthController(this.ref);

  String? get currentEmail {

    return ref
        .read(authRepositoryProvider)
        .currentUser
        ?.email;

  }

  Future<void> login({

    required String email,

    required String password,

  }) async {


    await ref
        .read(authRepositoryProvider)
        .login(
      email: email,
      password: password,
    );


  }




  Future<void> resetPassword(
      String email,
      ) async {


    await ref
        .read(authRepositoryProvider)
        .resetPassword(
      email,
    );


  }





  Future<void> signup({
    required String name,
    required String email,
    required String password,
  }) async {

    try {

      final credential =
      await ref
          .read(authRepositoryProvider)
          .signup(
        email: email,
        password: password,
      );

      final now = DateTime.now();

      final user = UserModel(
        id: credential.user!.uid,
        name: name,
        email: email,
        createdAt: now,
        updatedAt: now,
      );

      await ref
          .read(userRepositoryProvider)
          .createUserProfile(user);

      AppLogger.info(
        "Firestore profile created",
      );

      await ref
          .read(authRepositoryProvider)
          .sendEmailVerification();

      AppLogger.info(
        "Verification email sent",
      );

    } catch(e, stack){

      AppLogger.error(
        "Signup failed",
        e,
        stack,
      );

      await ref
          .read(authRepositoryProvider)
          .deleteCurrentUser();

      rethrow;
    }
  }




  Future<void> resendVerification() async {


    await ref
        .read(authRepositoryProvider)
        .sendEmailVerification();


  }





  Future<bool> checkVerification() async {


    return await ref
        .read(authRepositoryProvider)
        .reloadUser();


  }





  Future<void> logout() async {


    await ref
        .read(authRepositoryProvider)
        .logout();



    ref.invalidate(
      currentUserProvider,
    );


    ref.invalidate(
      userVillasProvider,
    );


    ref.invalidate(
      activeVillaProvider,
    );


  }


}