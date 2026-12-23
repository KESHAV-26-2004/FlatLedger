import '../core/utils/json_date_utils.dart';
import 'role.dart';

class MembershipModel {

  final String id;

  final String userId;

  final String villaId;

  final VillaRole role;

  final DateTime joinedAt;

  final bool active;

  final String? invitationId;

  final DateTime? leftAt;


  const MembershipModel({

    required this.id,
    required this.userId,
    required this.villaId,
    required this.role,
    required this.joinedAt,
    this.active=true,
    this.invitationId,
    this.leftAt,

  });



  factory MembershipModel.fromMap(
      Map<String,dynamic> map,
      String id,
      ){

    return MembershipModel(

      id:id,

      userId:map['userId'] ?? '',

      villaId:map['villaId'] ?? '',

      role:VillaRole.values.firstWhere(
              (e)=>e.name==map['role'],
          orElse:()=>VillaRole.member
      ),

      active:map['active'] ?? true,

      invitationId:map['invitationId'],

      joinedAt: parseJsonDate(map['joinedAt']),

      leftAt: parseNullableJsonDate(map['leftAt']),

    );

  }


  Map<String,dynamic> toMap(){

    return {

      'userId':userId,
      'villaId':villaId,
      'role':role.name,
      'active':active,
      'invitationId':invitationId,
      'joinedAt':joinedAt,
      'leftAt':leftAt,

    };

  }

}