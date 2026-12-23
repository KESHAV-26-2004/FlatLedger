enum SettlementStatus{
  pending,
  completed,
  cancelled
}


class SettlementModel{

  final String id;

  final String villaId;

  final String requestedBy;

  final String requestedFrom;

  final double amount;

  final SettlementStatus status;

  final DateTime createdAt;


  const SettlementModel({

    required this.id,
    required this.villaId,
    required this.requestedBy,
    required this.requestedFrom,
    required this.amount,
    required this.status,
    required this.createdAt,

  });

}