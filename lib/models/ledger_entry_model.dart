enum LedgerEntryType{
  expense,
  payment,
  settlement,
  reversal
}


class LedgerEntryModel{

  final String id;

  final String villaId;

  final LedgerEntryType type;

  final String title;

  final String description;

  final double amount;

  final String referenceId;

  final DateTime createdAt;


  const LedgerEntryModel({

    required this.id,
    required this.villaId,
    required this.type,
    required this.title,
    required this.description,
    required this.amount,
    required this.referenceId,
    required this.createdAt,

  });


  factory LedgerEntryModel.fromMap(
      Map<String,dynamic> map,
      String id,
      ){

    return LedgerEntryModel(

      id:id,

      villaId:map['villaId'] ?? '',

      type:
      LedgerEntryType.values.firstWhere(
              (e)=>e.name==map['type'],
          orElse:()=>LedgerEntryType.expense
      ),

      title:map['title'] ?? '',

      description:map['description'] ?? '',

      amount:(map['amount']??0).toDouble(),

      referenceId:
      map['referenceId'] ?? '',

      createdAt:
      map['createdAt']!=null
          ? (map['createdAt'] as dynamic).toDate()
          : DateTime.now(),

    );

  }


  Map<String,dynamic> toMap(){

    return {

      'villaId':villaId,
      'type':type.name,
      'title':title,
      'description':description,
      'amount':amount,
      'referenceId':referenceId,
      'createdAt':createdAt,

    };

  }

}