class PersonObligationModel {


  final String id;


  final String fromUserId;


  final String toUserId;


  final double amount;


  final double remainingAmount;



  const PersonObligationModel({


    required this.id,


    required this.fromUserId,


    required this.toUserId,


    required this.amount,


    required this.remainingAmount,


  });


}