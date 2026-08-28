enum ActivityType {

  expenseCreated,

  expenseVoided,

  paymentCreated,

}

class ActivityModel {

  final String id;

  final String villaId;

  final String userId;

  final ActivityType type;

  final String title;

  final String description;

  final double? amount;

  final String? referenceId;

  final String? actorName;

  final String? otherUserName;

  final DateTime createdAt;


  const ActivityModel({

    required this.id,

    required this.villaId,

    required this.userId,

    required this.type,

    required this.title,

    required this.description,

    this.amount,

    this.referenceId,

    this.actorName,

    this.otherUserName,

    required this.createdAt,

  });


  factory ActivityModel.fromMap(
      Map<String,dynamic> map,
      String id,
      ){

    return ActivityModel(

      id:id,

      villaId:
      map['villaId'] ?? '',

      userId:
      map['userId'] ?? '',

      type:
      ActivityType.values.firstWhere(
            (e) => e.name == map['type'],
        orElse: () => ActivityType.expenseCreated,
      ),

      title:
      map['title'] ?? '',

      description:
      map['description'] ?? '',

      amount:
      map['amount'] != null
          ? (map['amount'] as num).toDouble()
          : null,

      referenceId:
      map['referenceId'],

      actorName:
      map['actorName'],

      otherUserName:
      map['otherUserName'],

      createdAt:
      map['createdAt'] != null
          ? (map['createdAt'] as dynamic).toDate()
          : DateTime.now(),

    );
  }


  Map<String,dynamic> toMap(){

    return {

      'villaId':
      villaId,

      'userId':
      userId,

      'type':
      type.name,

      'title':
      title,

      'description':
      description,

      'amount':
      amount,

      'referenceId':
      referenceId,

      'actorName':
      actorName,

      'otherUserName':
      otherUserName,

      'createdAt':
      createdAt,

    };
  }
}