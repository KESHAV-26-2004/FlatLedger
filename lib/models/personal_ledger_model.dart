enum PersonalLedgerType {

  expense,

  payment,

  settlement,

  reversal,

}



class PersonalLedgerItemModel {


  final String id;


  final PersonalLedgerType type;


  final String title;


  final String description;


  final double amount;


  final DateTime createdAt;



  const PersonalLedgerItemModel({

    required this.id,

    required this.type,

    required this.title,

    required this.description,

    required this.amount,

    required this.createdAt,

  });


}