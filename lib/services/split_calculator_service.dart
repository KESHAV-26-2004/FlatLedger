import '../models/expense_split_model.dart';

class SplitParticipantInput {
  final String userId;
  final double? amount;
  final double? percentage;
  final double? shares;

  const SplitParticipantInput({
    required this.userId,
    this.amount,
    this.percentage,
    this.shares,
  });
}

class SplitCalculatorService {
  List<ExpenseSplitModel> calculate({
    required String villaId,
    required String expenseId,
    required double expenseAmount,
    required SplitType splitType,
    required List<SplitParticipantInput> participants,
    required String Function() newSplitId,
    DateTime? createdAt,
  }) {
    if (expenseAmount <= 0) {
      throw ArgumentError('Expense amount must be greater than zero.');
    }
    if (participants.isEmpty) {
      throw ArgumentError('At least one participant is required.');
    }

    final now = createdAt ?? DateTime.now();
    final totalCents = _toCents(expenseAmount);

    final splits = switch (splitType) {
      SplitType.equal => _equal(
        villaId: villaId,
        expenseId: expenseId,
        totalCents: totalCents,
        participants: participants,
        newSplitId: newSplitId,
        createdAt: now,
      ),
      SplitType.exact => _exact(
        villaId: villaId,
        expenseId: expenseId,
        totalCents: totalCents,
        participants: participants,
        newSplitId: newSplitId,
        createdAt: now,
      ),
      SplitType.percentage => _percentage(
        villaId: villaId,
        expenseId: expenseId,
        totalCents: totalCents,
        participants: participants,
        newSplitId: newSplitId,
        createdAt: now,
      ),
      SplitType.shares => _shares(
        villaId: villaId,
        expenseId: expenseId,
        totalCents: totalCents,
        participants: participants,
        newSplitId: newSplitId,
        createdAt: now,
      ),
      SplitType.oneToOne => _oneToOne(
        villaId: villaId,
        expenseId: expenseId,
        totalCents: totalCents,
        participants: participants,
        newSplitId: newSplitId,
        createdAt: now,
      ),
    };

    _assertTotal(splits, totalCents);
    return splits;
  }

  List<ExpenseSplitModel> _equal({
    required String villaId,
    required String expenseId,
    required int totalCents,
    required List<SplitParticipantInput> participants,
    required String Function() newSplitId,
    required DateTime createdAt,
  }) {
    final base = totalCents ~/ participants.length;
    var remainder = totalCents % participants.length;

    return participants.map((participant) {
      final cents = base + (remainder > 0 ? 1 : 0);
      if (remainder > 0) {
        remainder--;
      }
      return _split(
        villaId: villaId,
        expenseId: expenseId,
        userId: participant.userId,
        cents: cents,
        splitType: SplitType.equal,
        newSplitId: newSplitId,
        createdAt: createdAt,
      );
    }).toList();
  }

  List<ExpenseSplitModel> _exact({
    required String villaId,
    required String expenseId,
    required int totalCents,
    required List<SplitParticipantInput> participants,
    required String Function() newSplitId,
    required DateTime createdAt,
  }) {
    return participants.map((participant) {
      final amount = participant.amount;
      if (amount == null || amount < 0) {
        throw ArgumentError('Exact split requires non-negative amounts.');
      }
      return _split(
        villaId: villaId,
        expenseId: expenseId,
        userId: participant.userId,
        cents: _toCents(amount),
        splitType: SplitType.exact,
        newSplitId: newSplitId,
        createdAt: createdAt,
      );
    }).toList();
  }

  List<ExpenseSplitModel> _percentage({
    required String villaId,
    required String expenseId,
    required int totalCents,
    required List<SplitParticipantInput> participants,
    required String Function() newSplitId,
    required DateTime createdAt,
  }) {
    final totalPercentage = participants.fold<double>(
      0,
      (sum, participant) => sum + (participant.percentage ?? 0),
    );
    if ((totalPercentage - 100).abs() > 0.0001) {
      throw ArgumentError('Percentage split must total 100 percent.');
    }

    final raw =
        participants
            .map((participant) => totalCents * (participant.percentage! / 100))
            .toList();
    final cents = _roundedParts(raw, totalCents);

    return [
      for (var index = 0; index < participants.length; index++)
        _split(
          villaId: villaId,
          expenseId: expenseId,
          userId: participants[index].userId,
          cents: cents[index],
          percentage: participants[index].percentage,
          splitType: SplitType.percentage,
          newSplitId: newSplitId,
          createdAt: createdAt,
        ),
    ];
  }

  List<ExpenseSplitModel> _shares({
    required String villaId,
    required String expenseId,
    required int totalCents,
    required List<SplitParticipantInput> participants,
    required String Function() newSplitId,
    required DateTime createdAt,
  }) {
    final totalShares = participants.fold<double>(
      0,
      (sum, participant) => sum + (participant.shares ?? 0),
    );
    if (totalShares <= 0) {
      throw ArgumentError('Share split requires positive total shares.');
    }

    final raw =
        participants
            .map(
              (participant) =>
                  totalCents * ((participant.shares ?? 0) / totalShares),
            )
            .toList();
    final cents = _roundedParts(raw, totalCents);

    return [
      for (var index = 0; index < participants.length; index++)
        _split(
          villaId: villaId,
          expenseId: expenseId,
          userId: participants[index].userId,
          cents: cents[index],
          shares: participants[index].shares,
          splitType: SplitType.shares,
          newSplitId: newSplitId,
          createdAt: createdAt,
        ),
    ];
  }

  List<ExpenseSplitModel> _oneToOne({
    required String villaId,
    required String expenseId,
    required int totalCents,
    required List<SplitParticipantInput> participants,
    required String Function() newSplitId,
    required DateTime createdAt,
  }) {
    if (participants.length != 1) {
      throw ArgumentError('One-to-one split requires exactly one debtor.');
    }

    return [
      _split(
        villaId: villaId,
        expenseId: expenseId,
        userId: participants.first.userId,
        cents: totalCents,
        splitType: SplitType.oneToOne,
        newSplitId: newSplitId,
        createdAt: createdAt,
      ),
    ];
  }

  ExpenseSplitModel _split({
    required String villaId,
    required String expenseId,
    required String userId,
    required int cents,
    required SplitType splitType,
    required String Function() newSplitId,
    required DateTime createdAt,
    double? percentage,
    double? shares,
  }) {
    return ExpenseSplitModel(
      id: newSplitId(),
      villaId: villaId,
      expenseId: expenseId,
      userId: userId,
      amount: cents / 100,
      percentage: percentage,
      shares: shares,
      splitType: splitType,
      createdAt: createdAt,
    );
  }

  List<int> _roundedParts(List<double> rawParts, int expectedTotal) {
    final floors = rawParts.map((part) => part.floor()).toList();
    var remainder =
        expectedTotal - floors.fold<int>(0, (sum, value) => sum + value);

    final indexesByFraction = List<int>.generate(
      rawParts.length,
      (index) => index,
    )..sort((a, b) {
      final aFraction = rawParts[a] - rawParts[a].floor();
      final bFraction = rawParts[b] - rawParts[b].floor();
      return bFraction.compareTo(aFraction);
    });

    for (final index in indexesByFraction) {
      if (remainder <= 0) {
        break;
      }
      floors[index]++;
      remainder--;
    }

    return floors;
  }

  void _assertTotal(List<ExpenseSplitModel> splits, int expectedCents) {
    final actual = splits.fold<int>(
      0,
      (sum, split) => sum + _toCents(split.amount),
    );

    if (actual != expectedCents) {
      throw StateError('Total split amount must equal expense amount.');
    }
  }

  int _toCents(double amount) {
    return (amount * 100).round();
  }
}
