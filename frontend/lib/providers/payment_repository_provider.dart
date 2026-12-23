import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/payment_repository.dart';
import 'api_provider.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepository(
    apiClient: ref.read(apiClientProvider),
  );
});
