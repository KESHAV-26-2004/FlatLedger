import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';


class AuthRepository {

  final AuthService _service;


  AuthRepository(
      this._service,
      );


  Stream<User?> get authStateChanges =>
      _service.authStateChanges;


  User? get currentUser =>
      _service.currentUser;



  Future<UserCredential> login({
    required String email,
    required String password,
  }) {

    return _service.login(
      email: email,
      password: password,
    );

  }



  Future<UserCredential> signup({
    required String email,
    required String password,
  }) {

    return _service.signup(
      email: email,
      password: password,
    );

  }



  Future<void> resetPassword(
      String email,
      ) {

    return _service.resetPassword(
      email,
    );

  }



  Future<void> sendEmailVerification() {

    return _service.sendEmailVerification();

  }



  Future<bool> reloadUser() {

    return _service.reloadUser();

  }

  Future<void> deleteCurrentUser() {

    return _service.deleteCurrentUser();

  }

  Future<void> logout() {

    return _service.logout();

  }

}