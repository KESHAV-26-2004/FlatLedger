class PersonBalanceSummaryModel {


  // Current user paid
  final double youPaid;


  // Other user paid
  final double theyPaid;



  // Current user's share
  final double yourShare;



  // Other user's share
  final double theirShare;



  // Amount you have to give them
  final double youOwe;



  // Amount they have to give you
  final double theyOwe;



  // Positive = receive
  // Negative = pay
  final double netBalance;



  const PersonBalanceSummaryModel({

    required this.youPaid,

    required this.theyPaid,

    required this.yourShare,

    required this.theirShare,

    required this.youOwe,

    required this.theyOwe,

    required this.netBalance,

  });


}