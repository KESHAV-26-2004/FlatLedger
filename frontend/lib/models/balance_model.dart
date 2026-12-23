class BalanceModel {
  final String userId;

  final double paidAmount;

  final double owedAmount;

  final double balance;

  const BalanceModel({
    required this.userId,

    required this.paidAmount,

    required this.owedAmount,

    required this.balance,
  });

  factory BalanceModel.calculate({
    required String userId,

    required double paidAmount,

    required double owedAmount,
  }) {
    return BalanceModel(
      userId: userId,

      paidAmount: paidAmount,

      owedAmount: owedAmount,

      balance: paidAmount - owedAmount,
    );
  }
}

class PersonBalanceModel {
  final String userId;
  final double owesMe;
  final double iOwe;

  const PersonBalanceModel({
    required this.userId,
    required this.owesMe,
    required this.iOwe,
  });

  double get net =>
      owesMe - iOwe;
  bool get theyOweMe =>
      net > 0;
  bool get iOweThem =>
      net < 0;
  double get absoluteAmount =>
      net.abs();
}

class VillaBalanceSummary {
  final String currentUserId;
  final List<PersonBalanceModel> peopleWhoOweMe;
  final List<PersonBalanceModel> peopleIOwe;
  final double netBalance;

  const VillaBalanceSummary({
    required this.currentUserId,
    required this.peopleWhoOweMe,
    required this.peopleIOwe,
    required this.netBalance,
  });
}
