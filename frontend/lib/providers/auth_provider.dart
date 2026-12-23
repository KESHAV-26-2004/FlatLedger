import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/local_cache_service.dart';
import '../repositories/auth_repository.dart';
import '../repositories/user_repository.dart';
import '../models/user_model.dart';
import '../core/utils/app_logger.dart';
import '../services/user_service.dart';
import '../providers/current_user_provider.dart';
import '../providers/user_villas_provider.dart';
import '../providers/active_villa_provider.dart';
import '../providers/activity_provider.dart';
import '../providers/balance_provider.dart';
import '../providers/personal_ledger_provider.dart';
import '../providers/user_join_requests_provider.dart';
import '../providers/villa_expenses_provider.dart';
import '../providers/villa_join_requests_provider.dart';
import '../providers/villa_members_provider.dart';
import '../providers/villa_navigation_provider.dart';
import 'api_provider.dart';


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

  return UserService(
    apiClient: ref.read(apiClientProvider),
  );

});

final userRepositoryProvider =
Provider<UserRepository>((ref){

  return UserRepository(
    ref.read(userServiceProvider),
  );

});


final sessionUidProvider = Provider<String?>((ref) =>
    ref.watch(authStateProvider.select((state) => state.value?.uid)));

final authStateProvider =
StreamProvider<User?>((ref){

  return ref
      .watch(authRepositoryProvider)
      .authStateChanges;

});



class AuthNoticeNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setNotice(String? message) => state = message;
  void clear() => state = null;
}

final authNoticeProvider =
    NotifierProvider<AuthNoticeNotifier, String?>(AuthNoticeNotifier.new);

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





  DateTime? nextVerification;
  String? verificationUid;

  bool _isUncertainSignupError(Object error) {
    if (error is TimeoutException) return true;
    if (error is ApiException) {
      return error.isOffline ||
          error.statusCode >= 500 ||
          error.statusCode == 429 ||
          error.statusCode == 408;
    }
    return false;
  }

  Future<void> signup({
    required String name,
    required String email,
    required String password,
  }) async {

    String? createdUid;
    bool profileSaved = false;
    try {

      final credential =
      await ref
          .read(authRepositoryProvider)
          .signup(
        email: email,
        password: password,
      );

      createdUid = credential.user!.uid;
      final now = DateTime.now();

      final user = UserModel(
        id: credential.user!.uid,
        name: name,
        email: email,
        createdAt: now,
        updatedAt: now,
      );

      final userRepo = ref.read(userRepositoryProvider);
      try {
        await userRepo.createUserProfile(user);
        profileSaved = true;
      } catch (e) {
        if (_isUncertainSignupError(e)) {
          try {
            final existing = await userRepo.getCurrentUserProfile();
            if (existing != null) {
              profileSaved = true;
            }
          } catch (_) {
            // Keep the new Firebase user when backend status cannot be confirmed.
          }
        }
        if (!profileSaved) rethrow;
      }

      ref.invalidate(currentUserProvider);

      AppLogger.info(
        "Firestore profile created",
      );

      await resendVerification();

      AppLogger.info(
        "Verification email sent",
      );

    } catch(e, stack){

      AppLogger.error(
        "Signup failed",
        e,
        stack,
      );

      final repo = ref.read(authRepositoryProvider);
      if (!profileSaved &&
          !_isUncertainSignupError(e) &&
          createdUid != null &&
          repo.currentUser?.uid == createdUid) {
        await repo.deleteCurrentUser();
      }

      rethrow;
    }
  }




  Future<void> resendVerification() async {
    final repo = ref.read(authRepositoryProvider);
    final uid = repo.currentUser?.uid;
    if (uid == null) return;
    if (verificationUid == uid && nextVerification?.isAfter(DateTime.now()) == true) return;
    verificationUid = uid;
    nextVerification = DateTime.now().add(const Duration(seconds:60));
    await repo.sendEmailVerification();
  }





  Future<bool> checkVerification() async {


    return await ref
        .read(authRepositoryProvider)
        .reloadUser();


  }





  Future<void> clearSessionState({String? uid, bool preservePending = false}) async {
    ref.read(userServiceProvider).clearCache();
    ref.read(activityServiceProvider).clearCache();
    ref.read(apiClientProvider).clearCache(uid: uid, preservePending: preservePending);
    if (uid != null && uid.isNotEmpty) {
      await LocalCacheService().clearUser(uid, preservePending: preservePending);
    }

    ref.read(activeVillaProvider.notifier).clearVilla();
    ref.read(villaNavigationProvider.notifier).setIndex(0);

    ref.invalidate(currentUserProvider);
    ref.invalidate(userVillasProvider);
    ref.invalidate(userJoinRequestsProvider);
    ref.invalidate(villaBalanceProvider);
    ref.invalidate(villaMembersProvider);
    ref.invalidate(villaMembersByVillaIdProvider);
    ref.invalidate(homeActivityProvider);
    ref.invalidate(activityHistoryProvider);
    ref.invalidate(personPaymentTransactionsProvider);
    ref.invalidate(villaJoinRequestsProvider);
    ref.invalidate(villaExpensesProvider);
  }

  Future<void> sessionRevoked(String uid) async {
    if (ref.read(authRepositoryProvider).currentUser?.uid != uid) return;
    ref.read(authNoticeProvider.notifier).setNotice('Your session expired. Please sign in again.');
    await ref.read(authRepositoryProvider).logout();
    await clearSessionState(uid: uid, preservePending: true);
  }

  Future<void> logout() async {
    final uid = ref.read(authRepositoryProvider).currentUser?.uid;
    await ref.read(authRepositoryProvider).logout();
    await clearSessionState(uid: uid);
  }

  Future<void> handleAccountDisabled({String? uid}) async {
    final targetUid = uid ?? ref.read(authRepositoryProvider).currentUser?.uid;
    ref
        .read(authNoticeProvider.notifier)
        .setNotice('Your account has been disabled.');
    await ref.read(authRepositoryProvider).logout();
    await clearSessionState(uid: targetUid);
  }


}