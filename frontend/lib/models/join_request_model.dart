import '../core/utils/json_date_utils.dart';

enum JoinRequestStatus {
  pending,
  accepted,
  rejected,
  cancelled,
}


class JoinRequestModel {

  final String id;

  final String invitationId;

  final String villaId;

  final String userId;

  final JoinRequestStatus status;

  final DateTime createdAt;

  final DateTime? respondedAt;

  final String? respondedBy;

  final String? villaName;



  const JoinRequestModel({

    required this.id,

    required this.invitationId,

    required this.villaId,

    required this.userId,

    required this.status,

    required this.createdAt,

    this.respondedAt,

    this.respondedBy,

    this.villaName,

  });



  factory JoinRequestModel.fromMap(
      Map<String,dynamic> map,
      String id,
      ){

    return JoinRequestModel(

      id:id,

      invitationId:
      map['invitationId'] ?? '',


      villaId:
      map['villaId'] ?? '',


      userId:
      map['userId'] ?? '',


      status:
      JoinRequestStatus.values.firstWhere(
            (e)=>e.name == map['status'],
        orElse: ()=>JoinRequestStatus.pending,
      ),


      createdAt: parseJsonDate(map['createdAt']),

      respondedAt: parseNullableJsonDate(map['respondedAt']),


      respondedBy:
      map['respondedBy'],

      villaName:
      map['villaName'] as String?,

    );

  }



  Map<String,dynamic> toMap(){

    return {

      'invitationId':
      invitationId,


      'villaId':
      villaId,


      'userId':
      userId,


      'status':
      status.name,


      'createdAt':
      createdAt,


      'respondedAt':
      respondedAt,


      'respondedBy':
      respondedBy,

    };

  }

}