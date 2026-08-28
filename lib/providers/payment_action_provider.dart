import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/payment_service.dart';
import 'payment_repository_provider.dart';
import 'obligation_provider.dart';
import 'activity_provider.dart';
import 'refresh_provider.dart';
import 'auth_provider.dart';

final paymentActionProvider =
Provider<PaymentService>((ref){

  return PaymentService(

    paymentRepository:
    ref.read(
      paymentRepositoryProvider,
    ),

    obligationRepository:
    ref.read(
      obligationRepositoryProvider,
    ),

    activityRepository:
    ref.read(
      activityRepositoryProvider,
    ),

    userRepository:
    ref.read(
      userRepositoryProvider,
    ),

    appRefresh:
    ref.read(
      appRefreshProvider,
    ),

  );

});