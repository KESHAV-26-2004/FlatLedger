class PaymentModel {
  final String id;

  final String villaId;

  final String fromUserId;

  final String toUserId;

  final double amount;

  final Map<String, double> obligationAllocations;

  final bool voided;

  final String? note;

  final String? reversalForPaymentId;

  final DateTime createdAt;

  const PaymentModel({
    required this.id,
    required this.villaId,
    required this.fromUserId,
    required this.toUserId,
    required this.amount,
    this.obligationAllocations = const {},
    this.voided = false,
    this.note,
    this.reversalForPaymentId,
    required this.createdAt,
  });

  factory PaymentModel.fromMap(Map<String, dynamic> map, String id) {
    return PaymentModel(
      id: id,
      villaId: map['villaId'] ?? '',

      fromUserId: map['fromUserId'] ?? '',

      toUserId: map['toUserId'] ?? '',

      amount: (map['amount'] ?? 0).toDouble(),

      obligationAllocations: _allocationsFromMap(map['obligationAllocations']),

      voided: map['voided'] ?? false,

      note: map['note'],

      reversalForPaymentId:
      map['reversalForPaymentId'],

      createdAt:
          map['createdAt'] != null
              ? (map['createdAt'] as dynamic).toDate()
              : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'villaId': villaId,
      'fromUserId': fromUserId,
      'toUserId': toUserId,
      'amount': amount,
      'obligationAllocations': obligationAllocations,
      'voided': voided,
      'note': note,
      'reversalForPaymentId': reversalForPaymentId,
      'createdAt': createdAt,
    };
  }
}

Map<String, double> _allocationsFromMap(dynamic value) {
  if (value is! Map) {
    return {};
  }

  return value.map(
    (key, amount) => MapEntry(key.toString(), (amount as num).toDouble()),
  );
}
