import 'person_obligation_model.dart';

class PaymentArgs {


  final List<PersonObligationModel> obligations;


  final String userId;


  final String userName;


  final double remainingAmount;


  final String villaId;



  const PaymentArgs({

    required this.obligations,

    required this.userId,

    required this.userName,

    required this.remainingAmount,

    required this.villaId,

  });

}