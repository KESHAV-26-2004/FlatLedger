import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../core/constants/firestore_collections.dart';


class UserService {

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;


  Future<UserModel?> getUserProfile(
      String uid,
      ) async {


    final snapshot =
    await _firestore
        .collection(
        FirestoreCollections.users
    )
        .doc(uid)
        .get();



    if(!snapshot.exists){

      return null;

    }


    return UserModel.fromMap(
      snapshot.data()!,
      snapshot.id,
    );

  }



  Future<void> createUserProfile(
      UserModel user,
      ) async {


    await _firestore
        .collection(
        FirestoreCollections.users
    )
        .doc(user.id)
        .set(
      user.toMap(),
    );


  }

  Future<void> updateUserProfile({
    required String uid,
    required String name,
  }) async {

    await _firestore
        .collection(
      FirestoreCollections.users,
    )
        .doc(uid)
        .update({
      'name': name,
      'updatedAt': DateTime.now(),
    });
  }

}