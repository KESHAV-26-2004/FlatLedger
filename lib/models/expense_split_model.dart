enum SplitType {

  equal,

  exact,

  percentage,

  shares,

  oneToOne,

}



class ExpenseSplitModel {

  final String id;

  final String villaId;

  final String expenseId;

  final String userId;

  final double amount;

  final double? percentage;

  final double? shares;

  final SplitType splitType;

  final bool active;

  final DateTime createdAt;



  const ExpenseSplitModel({

    required this.id,

    required this.villaId,

    required this.expenseId,

    required this.userId,

    required this.amount,

    this.percentage,

    this.shares,

    required this.splitType,

    this.active=true,

    required this.createdAt,

  });



  factory ExpenseSplitModel.fromMap(
      Map<String,dynamic> map,
      String id,
      ){

    return ExpenseSplitModel(

      id:id,

      villaId:
      map['villaId'] ?? '',


      expenseId:
      map['expenseId'] ?? '',


      userId:
      map['userId'] ?? '',


      amount:
      (map['amount'] ?? 0).toDouble(),


      percentage:
      (map['percentage'] as num?)
          ?.toDouble(),


      shares:
      (map['shares'] as num?)
          ?.toDouble(),


      splitType:
      SplitType.values.firstWhere(
            (e)=>e.name == map['splitType'],
        orElse: ()=>SplitType.equal,
      ),


      active:
      map['active'] ?? true,


      createdAt:
      map['createdAt'] != null
          ? (map['createdAt'] as dynamic).toDate()
          : DateTime.now(),

    );

  }



  Map<String,dynamic> toMap(){

    return {

      'villaId':villaId,

      'expenseId':expenseId,

      'userId':userId,

      'amount':amount,

      'percentage':percentage,

      'shares':shares,

      'splitType':
      splitType.name,

      'active':active,

      'createdAt':createdAt,

    };

  }

}