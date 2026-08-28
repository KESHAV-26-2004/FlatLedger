import '../models/user_model.dart';
import '../services/user_service.dart';


class UserRepository {

  final UserService _service;


  UserRepository(
      this._service,
      );


  Future<UserModel?> getUserProfile(
      String uid,
      ) {

    return _service.getUserProfile(uid);

  }


  Future<void> createUserProfile(
      UserModel user,
      ) {

    return _service.createUserProfile(user);

  }

  Future<void> updateUserProfile({
    required String uid,
    required String name,
  }) {

    return _service.updateUserProfile(
      uid: uid,
      name: name,
    );
  }

}