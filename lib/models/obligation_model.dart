enum ObligationStatus {

  open,

  partial,

  settled,

  voided,

  reversal,

  cancelled,

  offset

}

class ObligationModel {
  final String id;

  final String villaId;

  final String expenseId;

  final String fromUserId;

  final String toUserId;

  final double amount;

  final double remainingAmount;

  final ObligationStatus status;

  final DateTime createdAt;

  final String? reversedObligationId;

  ObligationModel({
    required this.id,
    required this.villaId,
    required this.expenseId,
    required this.fromUserId,
    required this.toUserId,
    required this.amount,
    double? remainingAmount,
    ObligationStatus? status,
    DateTime? createdAt,
    this.reversedObligationId,
  }) : remainingAmount = remainingAmount ?? amount,
       status = status ?? ObligationStatus.open,
       createdAt = createdAt ?? DateTime.now();

  factory ObligationModel.fromMap(Map<String, dynamic> map, String id) {
    return ObligationModel(
      id: id,
      villaId: map['villaId'] ?? '',
      expenseId: map['expenseId'] ?? '',

      fromUserId: map['fromUserId'] ?? '',

      toUserId: map['toUserId'] ?? '',

      amount: (map['amount'] ?? 0).toDouble(),

      remainingAmount:
          (map['remainingAmount'] ?? map['amount'] ?? 0).toDouble(),

      status: ObligationStatus.values.firstWhere(
        (status) => status.name == map['status'],
        orElse: () {
          return map['settled'] == true
              ? ObligationStatus.settled
              : ObligationStatus.open;
        },
      ),

      createdAt:
          map['createdAt'] != null
              ? (map['createdAt'] as dynamic).toDate()
              : DateTime.now(),

      reversedObligationId: map['reversedObligationId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'villaId': villaId,
      'expenseId': expenseId,
      'fromUserId': fromUserId,
      'toUserId': toUserId,
      'amount': amount,
      'remainingAmount': remainingAmount,
      'status': status.name,
      'settled': status == ObligationStatus.settled,
      'createdAt': createdAt,
      'reversedObligationId': reversedObligationId,
    };
  }

  ObligationModel copyWith({
    double? remainingAmount,
    ObligationStatus? status,
  }) {
    return ObligationModel(
      id: id,
      villaId: villaId,
      expenseId: expenseId,
      fromUserId: fromUserId,
      toUserId: toUserId,
      amount: amount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      status: status ?? this.status,
      createdAt: createdAt,
      reversedObligationId: reversedObligationId,
    );
  }
}
