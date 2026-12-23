import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/person_obligation_model.dart';
import '../repositories/payment_repository.dart';
import 'payment_repository_provider.dart';
import 'refresh_provider.dart';

class PaymentActionController {
  final PaymentRepository paymentRepository;
  final AppRefresh appRefresh;

  PaymentActionController({
    required this.paymentRepository,
    required this.appRefresh,
  });

  Future<void> makePayment({
    required String villaId,
    required List<PersonObligationModel> obligations,
    required String fromUserId,
    required String toUserId,
    required double amount,
    String? note,
    String? idempotencyKey,
  }) async {
    await paymentRepository.submitPayment(
      villaId: villaId,
      toUserId: toUserId,
      amount: amount,
      note: note,
      idempotencyKey: idempotencyKey,
    );

    appRefresh.afterPaymentCreated(
      villaId: villaId,
      fromUserId: fromUserId,
      toUserId: toUserId,
    );
  }
}

final paymentActionProvider = Provider<PaymentActionController>((ref) {
  return PaymentActionController(
    paymentRepository: ref.read(paymentRepositoryProvider),
    appRefresh: ref.read(appRefreshProvider),
  );
});
