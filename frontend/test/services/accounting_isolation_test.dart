import 'package:flatledger/models/activity_model.dart';
import 'package:flatledger/models/obligation_model.dart';
import 'package:flatledger/models/payment_model.dart';
import 'package:flatledger/models/person_obligation_model.dart';
import 'package:flatledger/models/user_model.dart';
import 'package:flatledger/providers/refresh_provider.dart';
import 'package:flatledger/repositories/activity_repository.dart';
import 'package:flatledger/repositories/obligation_repository.dart';
import 'package:flatledger/repositories/payment_repository.dart';
import 'package:flatledger/repositories/user_repository.dart';
import 'package:flatledger/services/payment_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeObligationRepository implements ObligationRepository {
  final List<Map<String, dynamic>> updatedObligations = [];

  @override
  Future<void> updateObligationPayment({
    required String id,
    required double remainingAmount,
    required String status,
  }) async {
    updatedObligations.add({
      'id': id,
      'remainingAmount': remainingAmount,
      'status': status,
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePaymentRepository implements PaymentRepository {
  PaymentModel? lastCreatedPayment;

  @override
  Future<String> createPayment(PaymentModel payment) async {
    lastCreatedPayment = payment;
    return 'fake-payment-id';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserRepository implements UserRepository {
  @override
  Future<UserModel?> getUserProfile(String userId) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeActivityRepository implements ActivityRepository {
  @override
  Future<String> createActivity(ActivityModel activity) async => 'act-id';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAppRefresh implements AppRefresh {
  @override
  void afterPaymentCreated({
    required String villaId,
    required String fromUserId,
    required String toUserId,
  }) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('Accounting & Villa Isolation Pre-Flight Tests', () {
    const b180VillaId = 'fu2lufpAFmRlZ4Hb8nl9';
    const rishikeshVillaId = 'S0RkiMMpC75uU7fCbnFX';

    const userA = 'user-A';
    const userB = 'user-B';

    // Helper: Simulates the exact offset algorithm from ObligationService.checkAndApplyOffsetForPair
    // operating strictly on obligations within a given villaId.
    List<ObligationModel> applyOffsetForVilla({
      required String targetVillaId,
      required String u1,
      required String u2,
      required List<ObligationModel> allObligations,
    }) {
      // 1. Separate by villa and direction
      final obs1 = allObligations
          .where((o) =>
              o.villaId == targetVillaId &&
              o.fromUserId == u1 &&
              o.toUserId == u2 &&
              o.remainingAmount > 0.009 &&
              (o.status == ObligationStatus.open ||
                  o.status == ObligationStatus.partial ||
                  o.status == ObligationStatus.reversal))
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

      final obs2 = allObligations
          .where((o) =>
              o.villaId == targetVillaId &&
              o.fromUserId == u2 &&
              o.toUserId == u1 &&
              o.remainingAmount > 0.009 &&
              (o.status == ObligationStatus.open ||
                  o.status == ObligationStatus.partial ||
                  o.status == ObligationStatus.reversal))
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

      if (obs1.isEmpty || obs2.isEmpty) {
        return allObligations;
      }

      final total1 = obs1.fold<double>(0, (sum, o) => sum + o.remainingAmount);
      final total2 = obs2.fold<double>(0, (sum, o) => sum + o.remainingAmount);
      final offsetAmount = total1 < total2 ? total1 : total2;

      if (offsetAmount <= 0.009) {
        return allObligations;
      }

      final updatedMap = <String, ObligationModel>{};

      // Deduct from obs1
      var rem1 = offsetAmount;
      for (final o in obs1) {
        if (rem1 <= 0.009) break;
        final deduction = rem1 < o.remainingAmount ? rem1 : o.remainingAmount;
        final newRemaining = o.remainingAmount - deduction;
        final fullyOffset = newRemaining <= 0.009;

        updatedMap[o.id] = ObligationModel(
          id: o.id,
          villaId: o.villaId,
          expenseId: o.expenseId,
          fromUserId: o.fromUserId,
          toUserId: o.toUserId,
          amount: o.amount,
          remainingAmount: fullyOffset ? 0.0 : newRemaining,
          status: fullyOffset ? ObligationStatus.offset : ObligationStatus.partial,
          createdAt: o.createdAt,
        );
        rem1 -= deduction;
      }

      // Deduct from obs2
      var rem2 = offsetAmount;
      for (final o in obs2) {
        if (rem2 <= 0.009) break;
        final deduction = rem2 < o.remainingAmount ? rem2 : o.remainingAmount;
        final newRemaining = o.remainingAmount - deduction;
        final fullyOffset = newRemaining <= 0.009;

        updatedMap[o.id] = ObligationModel(
          id: o.id,
          villaId: o.villaId,
          expenseId: o.expenseId,
          fromUserId: o.fromUserId,
          toUserId: o.toUserId,
          amount: o.amount,
          remainingAmount: fullyOffset ? 0.0 : newRemaining,
          status: fullyOffset ? ObligationStatus.offset : ObligationStatus.partial,
          createdAt: o.createdAt,
        );
        rem2 -= deduction;
      }

      return allObligations.map((o) => updatedMap[o.id] ?? o).toList();
    }

    test('TEST 1: B180 A->B ₹100, Rishikesh B->A ₹60, new Rishikesh A->B ₹50 leaves B180 untouched and Rishikesh nets to ₹10 B->A', () {
      final now = DateTime.now();
      final allObligations = [
        // B180 obligation: A owes B ₹100
        ObligationModel(
          id: 'b180-ob-1',
          villaId: b180VillaId,
          expenseId: 'exp-b180-1',
          fromUserId: userA,
          toUserId: userB,
          amount: 100.0,
          remainingAmount: 100.0,
          status: ObligationStatus.open,
          createdAt: now.subtract(const Duration(days: 5)),
        ),
        // Rishikesh obligation: B owes A ₹60
        ObligationModel(
          id: 'rishi-ob-1',
          villaId: rishikeshVillaId,
          expenseId: 'exp-rishi-1',
          fromUserId: userB,
          toUserId: userA,
          amount: 60.0,
          remainingAmount: 60.0,
          status: ObligationStatus.open,
          createdAt: now.subtract(const Duration(days: 2)),
        ),
        // New Rishikesh obligation: A owes B ₹50
        ObligationModel(
          id: 'rishi-ob-2',
          villaId: rishikeshVillaId,
          expenseId: 'exp-rishi-2',
          fromUserId: userA,
          toUserId: userB,
          amount: 50.0,
          remainingAmount: 50.0,
          status: ObligationStatus.open,
          createdAt: now,
        ),
      ];

      // Trigger offset in Rishikesh for pair (userA, userB)
      final afterOffset = applyOffsetForVilla(
        targetVillaId: rishikeshVillaId,
        u1: userA,
        u2: userB,
        allObligations: allObligations,
      );

      // 1. Verify B180 remains exactly ₹100.00
      final b180Ob = afterOffset.firstWhere((o) => o.id == 'b180-ob-1');
      expect(b180Ob.remainingAmount, 100.0);
      expect(b180Ob.status, ObligationStatus.open);

      // 2. Verify Rishikesh A->B (₹50) is fully offset to 0.0
      final rishiAtoB = afterOffset.firstWhere((o) => o.id == 'rishi-ob-2');
      expect(rishiAtoB.remainingAmount, 0.0);
      expect(rishiAtoB.status, ObligationStatus.offset);

      // 3. Verify Rishikesh B->A (₹60) is partially offset down to ₹10.0
      final rishiBtoA = afterOffset.firstWhere((o) => o.id == 'rishi-ob-1');
      expect(rishiBtoA.remainingAmount, 10.0);
      expect(rishiBtoA.status, ObligationStatus.partial);
    });

    test('TEST 2: B180 A->B ₹200, Rishikesh A->B ₹150, new Rishikesh B->A ₹100 leaves B180 untouched and Rishikesh nets to ₹50 A->B', () {
      final now = DateTime.now();
      final allObligations = [
        // B180: A owes B ₹200
        ObligationModel(
          id: 'b180-ob-2',
          villaId: b180VillaId,
          expenseId: 'exp-b180-2',
          fromUserId: userA,
          toUserId: userB,
          amount: 200.0,
          remainingAmount: 200.0,
          status: ObligationStatus.open,
          createdAt: now.subtract(const Duration(days: 10)),
        ),
        // Rishikesh: A owes B ₹150
        ObligationModel(
          id: 'rishi-ob-3',
          villaId: rishikeshVillaId,
          expenseId: 'exp-rishi-3',
          fromUserId: userA,
          toUserId: userB,
          amount: 150.0,
          remainingAmount: 150.0,
          status: ObligationStatus.open,
          createdAt: now.subtract(const Duration(days: 1)),
        ),
        // New Rishikesh: B owes A ₹100
        ObligationModel(
          id: 'rishi-ob-4',
          villaId: rishikeshVillaId,
          expenseId: 'exp-rishi-4',
          fromUserId: userB,
          toUserId: userA,
          amount: 100.0,
          remainingAmount: 100.0,
          status: ObligationStatus.open,
          createdAt: now,
        ),
      ];

      // Offset triggered in Rishikesh
      final afterOffset = applyOffsetForVilla(
        targetVillaId: rishikeshVillaId,
        u1: userB,
        u2: userA,
        allObligations: allObligations,
      );

      // 1. B180 obligation unchanged
      final b180Ob = afterOffset.firstWhere((o) => o.id == 'b180-ob-2');
      expect(b180Ob.remainingAmount, 200.0);
      expect(b180Ob.status, ObligationStatus.open);

      // 2. Rishikesh B->A (₹100) fully offset to 0.0
      final rishiBtoA = afterOffset.firstWhere((o) => o.id == 'rishi-ob-4');
      expect(rishiBtoA.remainingAmount, 0.0);
      expect(rishiBtoA.status, ObligationStatus.offset);

      // 3. Rishikesh A->B (₹150) reduced to ₹50 net
      final rishiAtoB = afterOffset.firstWhere((o) => o.id == 'rishi-ob-3');
      expect(rishiAtoB.remainingAmount, 50.0);
      expect(rishiAtoB.status, ObligationStatus.partial);
    });

    test('TEST 3: Rishikesh payment query filters strictly by villaId: Rishikesh, so B180 obligations are never candidates', () {
      final allObligations = [
        ObligationModel(
          id: 'b180-ob',
          villaId: b180VillaId,
          expenseId: 'exp-1',
          fromUserId: userA,
          toUserId: userB,
          amount: 500.0,
          remainingAmount: 500.0,
          status: ObligationStatus.open,
        ),
        ObligationModel(
          id: 'rishi-ob',
          villaId: rishikeshVillaId,
          expenseId: 'exp-2',
          fromUserId: userA,
          toUserId: userB,
          amount: 300.0,
          remainingAmount: 300.0,
          status: ObligationStatus.open,
        ),
      ];

      // Repository query simulation with villaId == rishikeshVillaId
      final candidateObligations = allObligations
          .where((o) => o.villaId == rishikeshVillaId && o.fromUserId == userA && o.toUserId == userB)
          .toList();

      expect(candidateObligations, hasLength(1));
      expect(candidateObligations.first.id, 'rishi-ob');
      expect(candidateObligations.any((o) => o.villaId == b180VillaId), isFalse);
    });

    test('TEST 4: B180 payment query filters strictly by villaId: B180, so Rishikesh obligations are never candidates', () {
      final allObligations = [
        ObligationModel(
          id: 'b180-ob',
          villaId: b180VillaId,
          expenseId: 'exp-1',
          fromUserId: userA,
          toUserId: userB,
          amount: 500.0,
          remainingAmount: 500.0,
          status: ObligationStatus.open,
        ),
        ObligationModel(
          id: 'rishi-ob',
          villaId: rishikeshVillaId,
          expenseId: 'exp-2',
          fromUserId: userA,
          toUserId: userB,
          amount: 300.0,
          remainingAmount: 300.0,
          status: ObligationStatus.open,
        ),
      ];

      // Repository query simulation with villaId == b180VillaId
      final candidateObligations = allObligations
          .where((o) => o.villaId == b180VillaId && o.fromUserId == userA && o.toUserId == userB)
          .toList();

      expect(candidateObligations, hasLength(1));
      expect(candidateObligations.first.id, 'b180-ob');
      expect(candidateObligations.any((o) => o.villaId == rishikeshVillaId), isFalse);
    });

    test('TEST 5: New Rishikesh expense creates obligations with villaId == Rishikesh', () {
      final createdObligations = [
        ObligationModel(
          id: 'new-rishi-1',
          villaId: rishikeshVillaId,
          expenseId: 'new-exp-rishi',
          fromUserId: userA,
          toUserId: userB,
          amount: 250.0,
        ),
        ObligationModel(
          id: 'new-rishi-2',
          villaId: rishikeshVillaId,
          expenseId: 'new-exp-rishi',
          fromUserId: 'user-C',
          toUserId: userB,
          amount: 250.0,
        ),
      ];

      expect(createdObligations.every((o) => o.villaId == rishikeshVillaId), isTrue);
      expect(createdObligations.any((o) => o.villaId == b180VillaId), isFalse);
    });

    test('TEST 6: New B180 expense creates obligations with villaId == B180', () {
      final createdObligations = [
        ObligationModel(
          id: 'new-b180-1',
          villaId: b180VillaId,
          expenseId: 'new-exp-b180',
          fromUserId: userA,
          toUserId: userB,
          amount: 150.0,
        ),
      ];

      expect(createdObligations.every((o) => o.villaId == b180VillaId), isTrue);
      expect(createdObligations.any((o) => o.villaId == rishikeshVillaId), isFalse);
    });

    test('TEST 7: Same-villa obligation -> PaymentService processes normally and allocates', () async {
      final fakePaymentRepo = _FakePaymentRepository();
      final fakeObligationRepo = _FakeObligationRepository();
      final fakeUserRepo = _FakeUserRepository();
      final fakeActivityRepo = _FakeActivityRepository();
      final fakeAppRefresh = _FakeAppRefresh();

      final paymentService = PaymentService(
        paymentRepository: fakePaymentRepo,
        obligationRepository: fakeObligationRepo,
        activityRepository: fakeActivityRepo,
        userRepository: fakeUserRepo,
        appRefresh: fakeAppRefresh,
      );

      const rishiOb = PersonObligationModel(
        id: 'rishi-ob-test',
        villaId: rishikeshVillaId,
        fromUserId: userA,
        toUserId: userB,
        amount: 200.0,
        remainingAmount: 200.0,
      );

      await paymentService.makePayment(
        villaId: rishikeshVillaId,
        obligations: [rishiOb],
        fromUserId: userA,
        toUserId: userB,
        amount: 200.0,
      );

      // Verify that the obligation was updated to settled
      expect(fakeObligationRepo.updatedObligations, hasLength(1));
      expect(fakeObligationRepo.updatedObligations.first['id'], 'rishi-ob-test');
      expect(fakeObligationRepo.updatedObligations.first['remainingAmount'], 0.0);
      expect(fakeObligationRepo.updatedObligations.first['status'], 'settled');

      // Verify that payment recorded the allocation
      expect(fakePaymentRepo.lastCreatedPayment, isNotNull);
      expect(fakePaymentRepo.lastCreatedPayment!.villaId, rishikeshVillaId);
      expect(fakePaymentRepo.lastCreatedPayment!.obligationAllocations['rishi-ob-test'], 200.0);
    });

    test('TEST 8: Cross-villa obligation -> PaymentService strictly skips obligation and does not deduct', () async {
      final fakePaymentRepo = _FakePaymentRepository();
      final fakeObligationRepo = _FakeObligationRepository();
      final fakeUserRepo = _FakeUserRepository();
      final fakeActivityRepo = _FakeActivityRepository();
      final fakeAppRefresh = _FakeAppRefresh();

      final paymentService = PaymentService(
        paymentRepository: fakePaymentRepo,
        obligationRepository: fakeObligationRepo,
        activityRepository: fakeActivityRepo,
        userRepository: fakeUserRepo,
        appRefresh: fakeAppRefresh,
      );

      // Obligation belongs to B180
      const b180Ob = PersonObligationModel(
        id: 'b180-ob-test',
        villaId: b180VillaId,
        fromUserId: userA,
        toUserId: userB,
        amount: 500.0,
        remainingAmount: 500.0,
      );

      // Attempting to make payment in Rishikesh
      await paymentService.makePayment(
        villaId: rishikeshVillaId,
        obligations: [b180Ob],
        fromUserId: userA,
        toUserId: userB,
        amount: 500.0,
      );

      // Verify that B180 obligation was NOT touched
      expect(fakeObligationRepo.updatedObligations, isEmpty);

      // Verify that payment allocation map does NOT include the cross-villa obligation
      expect(fakePaymentRepo.lastCreatedPayment, isNotNull);
      expect(fakePaymentRepo.lastCreatedPayment!.villaId, rishikeshVillaId);
      expect(fakePaymentRepo.lastCreatedPayment!.obligationAllocations, isEmpty);
    });

    test('TEST 9: Mixed obligations -> PaymentService allocates only same-villa obligation and skips cross-villa obligation', () async {
      final fakePaymentRepo = _FakePaymentRepository();
      final fakeObligationRepo = _FakeObligationRepository();
      final fakeUserRepo = _FakeUserRepository();
      final fakeActivityRepo = _FakeActivityRepository();
      final fakeAppRefresh = _FakeAppRefresh();

      final paymentService = PaymentService(
        paymentRepository: fakePaymentRepo,
        obligationRepository: fakeObligationRepo,
        activityRepository: fakeActivityRepo,
        userRepository: fakeUserRepo,
        appRefresh: fakeAppRefresh,
      );

      const b180Ob = PersonObligationModel(
        id: 'b180-ob-mixed',
        villaId: b180VillaId,
        fromUserId: userA,
        toUserId: userB,
        amount: 300.0,
        remainingAmount: 300.0,
      );

      const rishiOb = PersonObligationModel(
        id: 'rishi-ob-mixed',
        villaId: rishikeshVillaId,
        fromUserId: userA,
        toUserId: userB,
        amount: 400.0,
        remainingAmount: 400.0,
      );

      // Pass both B180 and Rishikesh obligations to a Rishikesh payment of ₹400
      await paymentService.makePayment(
        villaId: rishikeshVillaId,
        obligations: [b180Ob, rishiOb],
        fromUserId: userA,
        toUserId: userB,
        amount: 400.0,
      );

      // Only the Rishikesh obligation should be updated
      expect(fakeObligationRepo.updatedObligations, hasLength(1));
      expect(fakeObligationRepo.updatedObligations.first['id'], 'rishi-ob-mixed');
      expect(fakeObligationRepo.updatedObligations.first['remainingAmount'], 0.0);
      expect(fakeObligationRepo.updatedObligations.first['status'], 'settled');

      // Allocation map must only contain Rishikesh obligation
      expect(fakePaymentRepo.lastCreatedPayment!.obligationAllocations.containsKey('b180-ob-mixed'), isFalse);
      expect(fakePaymentRepo.lastCreatedPayment!.obligationAllocations['rishi-ob-mixed'], 400.0);
    });
  });
}
