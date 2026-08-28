import 'expense_split_model.dart';

enum ExpenseStatus {
  active,
  voided,
  reversed,
}

class ExpenseModel {

  final String id;

  final String villaId;

  final String title;

  final String description;

  final String? category;

  final double amount;

  final String paidBy;

  final String createdBy;

  final DateTime createdAt;

  final DateTime updatedAt;

  final ExpenseStatus status;

  final SplitType splitType;

  final String? voidedBy;

  final DateTime? voidedAt;

  final String? reversalForExpenseId;

  final bool locked;

  final String? correctedExpenseId;

  const ExpenseModel({
    required this.id,
    required this.villaId,
    required this.title,
    required this.description,
    this.category,
    required this.amount,
    required this.paidBy,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.status = ExpenseStatus.active,
    this.splitType = SplitType.equal,
    this.voidedBy,
    this.voidedAt,
    this.reversalForExpenseId,
    this.locked = false,
    this.correctedExpenseId,
  });

  bool get isVoided =>
      status == ExpenseStatus.voided;

  factory ExpenseModel.fromMap(
      Map<String,dynamic> map,
      String id,
      ){

    return ExpenseModel(
      id:id,

      villaId:map['villaId'] ?? '',

      title:map['title'] ?? '',

      description:map['description'] ?? '',

      category:map['category'],

      amount:(map['amount'] ?? 0).toDouble(),

      paidBy:map['paidBy'] ?? '',

      createdBy:map['createdBy'] ?? '',

      createdAt:
      map['createdAt'] != null
          ? (map['createdAt'] as dynamic).toDate()
          : DateTime.now(),

      updatedAt:
      map['updatedAt'] != null
          ? (map['updatedAt'] as dynamic).toDate()
          : DateTime.now(),

      status:
      ExpenseStatus.values.firstWhere(
              (e)=>e.name == map['status'],
          orElse:()=>ExpenseStatus.active
      ),

      splitType:
      SplitType.values.firstWhere(
              (e)=>e.name == map['splitType'],
          orElse:()=>SplitType.equal
      ),

      voidedBy:
      map['voidedBy'],

      voidedAt:
      map['voidedAt'] != null
          ? (map['voidedAt'] as dynamic).toDate()
          : null,

      reversalForExpenseId:
      map['reversalForExpenseId'],

      locked:
      map['locked'] ?? false,

      correctedExpenseId:
      map['correctedExpenseId'],
    );

  }

  Map<String,dynamic> toMap(){

    return {

      'villaId':villaId,

      'title':title,

      'description':description,

      'category':category,

      'amount':amount,

      'paidBy':paidBy,

      'createdBy':createdBy,

      'createdAt':createdAt,

      'updatedAt':updatedAt,

      'status':status.name,

      'splitType':splitType.name,

      'voidedBy':voidedBy,

      'voidedAt':voidedAt,

      'reversalForExpenseId':
      reversalForExpenseId,

      'locked':locked,

      'correctedExpenseId':
      correctedExpenseId,

    };

  }

}