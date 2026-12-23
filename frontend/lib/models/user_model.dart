import '../core/utils/json_date_utils.dart';

class UserModel {

  final String id;

  final String name;

  final String email;

  final String? photoUrl;

  final bool active;

  final DateTime createdAt;

  final DateTime updatedAt;


  const UserModel({

    required this.id,

    required this.name,

    required this.email,

    this.photoUrl,

    this.active = true,

    required this.createdAt,

    required this.updatedAt,

  });



  factory UserModel.fromMap(
      Map<String,dynamic> map,
      String id,
      ){

    return UserModel(

      id:id,

      name:map['name'] ?? '',

      email:map['email'] ?? '',

      photoUrl:map['photoUrl'],

      active:map['active'] ?? true,


      createdAt: parseJsonDate(map['createdAt']),

      updatedAt: parseJsonDate(map['updatedAt']),

    );

  }



  Map<String,dynamic> toMap(){

    return {

      'name':name,

      'email':email,

      'photoUrl':photoUrl,

      'active':active,

      'createdAt':createdAt,

      'updatedAt':updatedAt,

    };

  }



  UserModel copyWith({

    String? name,

    String? photoUrl,

    bool? active,

    DateTime? updatedAt,

  }){

    return UserModel(

      id:id,

      name:name ?? this.name,

      email:email,

      photoUrl:photoUrl ?? this.photoUrl,

      active:active ?? this.active,

      createdAt:createdAt,

      updatedAt:
      updatedAt ?? DateTime.now(),

    );

  }

}