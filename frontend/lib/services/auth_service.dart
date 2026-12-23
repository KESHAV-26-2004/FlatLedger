import 'package:firebase_auth/firebase_auth.dart';
import '../core/utils/app_logger.dart';

String _handleAuthError(FirebaseAuthException e) {

  switch(e.code) {

    case 'invalid-credential':
      return "Email or password is incorrect";

    case 'user-not-found':
      return "No account found with this email";

    case 'wrong-password':
      return "Incorrect password";

    case 'invalid-email':
      return "Enter a valid email address";

    case 'email-already-in-use':
      return "An account already exists with this email";

    case 'weak-password':
      return "Password should be at least 6 characters";

    case 'network-request-failed':
      return "Network error. Check your internet connection";

    default:
      return "Something went wrong. Please try again";
  }
}

class AuthService {

  final FirebaseAuth _auth = FirebaseAuth.instance;


  Stream<User?> get authStateChanges =>
      _auth.userChanges();

  User? get currentUser =>
      _auth.currentUser;


  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {

    try {

      final result =
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );


      AppLogger.info(
        "Login successful: ${result.user?.uid}",
      );


      return result;


    } catch(e, stack){

      AppLogger.error(
        "Login failed",
        e,
        stack,
      );

      if(e is FirebaseAuthException){
        throw Exception(
          _handleAuthError(e),
        );
      }

      rethrow;

    }

  }

  Future<void> resetPassword(
      String email,
      ) async {

    try {

      await _auth.sendPasswordResetEmail(
        email: email,
      );

      AppLogger.info(
        "Password reset email sent",
      );

    } catch(e, stack){

      AppLogger.error(
        "Password reset failed",
        e,
        stack,
      );

      rethrow;

    }

  }

  Future<UserCredential> signup({
    required String email,
    required String password,
  }) async {


    try {


      final result =
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );


      AppLogger.info(
        "User created: ${result.user?.uid}",
      );


      return result;


    }catch(e,stack){


      AppLogger.error(
        "Signup failed",
        e,
        stack,
      );


      rethrow;


    }

  }

  Future<void> sendEmailVerification() async {

    final user = _auth.currentUser;

    if(user != null && !user.emailVerified){

      await user.sendEmailVerification();

      AppLogger.info(
        "Verification mail sent",
      );

    }
  }

  Future<bool> reloadUser() async {
    await _auth.currentUser?.reload();

    final user = _auth.currentUser;
    final verified = user?.emailVerified ?? false;

    if (user != null && verified) {
      // Force-refresh the ID token so the backend immediately receives
      // email_verified: true in the Bearer JWT.
      await user.getIdToken(true);
    }

    AppLogger.info(
      "Reload verification status: $verified",
    );

    return verified;
  }

  Future<void> deleteCurrentUser() async {
    try {

      await _auth.currentUser?.delete();

      AppLogger.info(
        "Firebase user deleted after failed signup",
      );

    } catch(e, stack){

      AppLogger.error(
        "Failed deleting Firebase user",
        e,
        stack,
      );

      rethrow;
    }
  }

  Future<void> logout() async {

    await _auth.signOut();

  }

}