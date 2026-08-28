import 'role.dart';


enum InvitationStatus{
  pending,
  accepted,
  expired,
  cancelled
}


class InvitationModel {

  final String id;

  final String villaId;

  final String createdBy;

  final String token;

  final String? invitedEmail;

  final VillaRole role;

  final InvitationStatus status;

  final int maxUses;

  final int usedCount;

  final String? acceptedBy;

  final DateTime? acceptedAt;

  final DateTime createdAt;

  final DateTime expiresAt;


  const InvitationModel({

    required this.id,
    required this.villaId,
    required this.createdBy,
    required this.token,
    this.invitedEmail,
    this.role=VillaRole.member,
    required this.status,
    this.maxUses=1,
    this.usedCount=0,
    this.acceptedBy,
    this.acceptedAt,
    required this.createdAt,
    required this.expiresAt,

  });


  factory InvitationModel.fromMap(
      Map<String,dynamic> map,
      String id,
      ){

    return InvitationModel(

      id:id,

      villaId:map['villaId'] ?? '',

      createdBy:map['createdBy'] ?? '',

      token:map['token'] ?? '',

      invitedEmail:map['invitedEmail'],

      role:VillaRole.values.firstWhere(
              (e)=>e.name==map['role'],
          orElse:()=>VillaRole.member
      ),

      status:InvitationStatus.values.firstWhere(
              (e)=>e.name==map['status'],
          orElse:()=>InvitationStatus.pending
      ),

      maxUses:map['maxUses'] ?? 1,

      usedCount:map['usedCount'] ?? 0,


      acceptedBy:map['acceptedBy'],

      acceptedAt:
      map['acceptedAt']!=null
          ? (map['acceptedAt'] as dynamic).toDate()
          : null,


      createdAt:
      map['createdAt']!=null
          ? (map['createdAt'] as dynamic).toDate()
          : DateTime.now(),


      expiresAt:
      map['expiresAt']!=null
          ? (map['expiresAt'] as dynamic).toDate()
          : DateTime.now(),

    );

  }



  Map<String,dynamic> toMap(){

    return {

      'villaId':villaId,
      'createdBy':createdBy,
      'token':token,
      'invitedEmail':invitedEmail,
      'role':role.name,
      'status':status.name,

      'maxUses':maxUses,
      'usedCount':usedCount,

      'acceptedBy':acceptedBy,
      'acceptedAt':acceptedAt,

      'createdAt':createdAt,
      'expiresAt':expiresAt,

    };

  }


}