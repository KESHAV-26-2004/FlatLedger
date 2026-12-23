import 'package:flatledger/models/expense_split_model.dart';
import 'package:flatledger/services/split_calculator_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SplitCalculatorService', () {
    late SplitCalculatorService service;
    var idCounter = 0;

    String nextId() {
      idCounter++;
      return 'split-$idCounter';
    }

    setUp(() {
      service = SplitCalculatorService();
      idCounter = 0;
    });

    test('creates equal splits that exactly match the expense amount', () {
      final splits = service.calculate(
        villaId: 'villa-1',
        expenseId: 'expense-1',
        expenseAmount: 5000,
        splitType: SplitType.equal,
        participants: const [
          SplitParticipantInput(userId: 'keshav'),
          SplitParticipantInput(userId: 'rahul'),
          SplitParticipantInput(userId: 'aman'),
          SplitParticipantInput(userId: 'john'),
          SplitParticipantInput(userId: 'sarah'),
        ],
        newSplitId: nextId,
      );

      expect(splits, hasLength(5));
      expect(splits.map((split) => split.amount), everyElement(1000));
      expect(splits.fold<double>(0, (sum, split) => sum + split.amount), 5000);
    });

    test('validates exact splits against the expense amount', () {
      expect(
        () => service.calculate(
          villaId: 'villa-1',
          expenseId: 'expense-1',
          expenseAmount: 3000,
          splitType: SplitType.exact,
          participants: const [
            SplitParticipantInput(userId: 'rahul', amount: 500),
            SplitParticipantInput(userId: 'aman', amount: 700),
          ],
          newSplitId: nextId,
        ),
        throwsStateError,
      );
    });

    test('creates percentage splits with cent-safe rounding', () {
      final splits = service.calculate(
        villaId: 'villa-1',
        expenseId: 'expense-1',
        expenseAmount: 100,
        splitType: SplitType.percentage,
        participants: const [
          SplitParticipantInput(userId: 'a', percentage: 33.33),
          SplitParticipantInput(userId: 'b', percentage: 33.33),
          SplitParticipantInput(userId: 'c', percentage: 33.34),
        ],
        newSplitId: nextId,
      );

      expect(splits.fold<double>(0, (sum, split) => sum + split.amount), 100);
      expect(splits.map((split) => split.amount), [33.33, 33.33, 33.34]);
    });

    test('creates share-based splits', () {
      final splits = service.calculate(
        villaId: 'villa-1',
        expenseId: 'expense-1',
        expenseAmount: 1200,
        splitType: SplitType.shares,
        participants: const [
          SplitParticipantInput(userId: 'rahul', shares: 2),
          SplitParticipantInput(userId: 'aman', shares: 1),
        ],
        newSplitId: nextId,
      );

      expect(splits.map((split) => split.amount), [800, 400]);
    });

    test('creates one-to-one splits for a single debtor', () {
      final splits = service.calculate(
        villaId: 'villa-1',
        expenseId: 'expense-1',
        expenseAmount: 700,
        splitType: SplitType.oneToOne,
        participants: const [SplitParticipantInput(userId: 'rahul')],
        newSplitId: nextId,
      );

      expect(splits, hasLength(1));
      expect(splits.single.userId, 'rahul');
      expect(splits.single.amount, 700);
    });
  });
}
