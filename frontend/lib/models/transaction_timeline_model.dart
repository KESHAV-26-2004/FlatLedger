enum TransactionTimelineType {

  expense,

  payment,

  settlement,

  voided,

  reversal

}



class TransactionTimelineModel {


  final String id;


  final String villaId;


  final TransactionTimelineType type;


  final String title;


  final String description;


  final double amount;


  final String referenceId;


  final String? relatedUserId;


  final DateTime createdAt;



  const TransactionTimelineModel({

    required this.id,

    required this.villaId,

    required this.type,

    required this.title,

    required this.description,

    required this.amount,

    required this.referenceId,

    this.relatedUserId,

    required this.createdAt,

  });



}