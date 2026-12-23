import 'package:uuid/uuid.dart';

import '../models/payment_model.dart';
import '../services/api_client.dart';

class PaymentPage {
  final List<PaymentModel> payments;
  final String? lastOutgoingDocument;
  final String? lastIncomingDocument;
  final bool hasMore;

  PaymentPage({
    required this.payments,
    required this.lastOutgoingDocument,
    required this.lastIncomingDocument,
    required this.hasMore,
  });
}

class PaymentRepository {
  final ApiClient _api;
  final Uuid _uuid;

  PaymentRepository({ApiClient? apiClient, Uuid? uuid})
      : _api = apiClient ?? ApiClient(),
        _uuid = uuid ?? const Uuid();

  /// Preserved for unit-test compatibility with accounting_isolation_test.dart.
  Future<String> createPayment(PaymentModel payment) async {
    final res = await _api.post(
      '/villas/${payment.villaId}/payments',
      idempotencyKey: _uuid.v4(),
      body: {
        'toUserId': payment.toUserId,
        'amount': payment.amount,
        if (payment.note != null) 'note': payment.note,
      },
    );
    final raw = res['payment'] as Map<String, dynamic>?;
    return (raw?['id'] as String?) ?? '';
  }

  Future<bool> checkPaymentRecorded({
    required String villaId,
    required String idempotencyKey,
  }) async {
    final res = await _api.get(
      '/villas/$villaId/payments/status',
      query: {'key': idempotencyKey},
    );
    return res['found'] == true;
  }

  Future<String> submitPayment({
    required String villaId,
    required String toUserId,
    required double amount,
    String? note,
    String? idempotencyKey,
  }) async {
    final res = await _api.post(
      '/villas/$villaId/payments',
      idempotencyKey: idempotencyKey ?? _uuid.v4(),
      body: {
        'toUserId': toUserId,
        'amount': amount,
        if (note != null) 'note': note,
      },
    );
    final raw = res['payment'] as Map<String, dynamic>?;
    return (raw?['id'] as String?) ?? '';
  }

  Future<PaymentPage> getPaymentsBetweenUsersPaginated({
    required String villaId,
    required String user1,
    required String user2,
    int limit = 4,
    String? lastOutgoingDocument,
    String? lastIncomingDocument,
  }) async {
    final res = await _api.get(
      '/villas/$villaId/people/$user2/ledger',
      query: {
        'limit': '$limit',
        'includeSummary': 'false',
        if (lastOutgoingDocument != null) 'outgoingCursor': lastOutgoingDocument,
        if (lastIncomingDocument != null) 'incomingCursor': lastIncomingDocument,
      },
    );

    final list = res['payments'];
    final payments = (list is List)
        ? list
            .whereType<Map<String, dynamic>>()
            .map((raw) => PaymentModel.fromMap(raw, raw['id'] as String? ?? ''))
            .toList()
        : <PaymentModel>[];

    return PaymentPage(
      payments: payments,
      lastOutgoingDocument: res['nextOutgoingCursor'] as String?,
      lastIncomingDocument: res['nextIncomingCursor'] as String?,
      hasMore: res['hasMore'] as bool? ?? false,
    );
  }
}
