import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../services/obligation_service.dart';
import '../repositories/obligation_repository.dart';



final obligationServiceProvider =
Provider<ObligationService>((ref){

  return ObligationService();

});



final obligationRepositoryProvider =
Provider<ObligationRepository>((ref){

  return ObligationRepository(
    ref.read(
      obligationServiceProvider,
    ),
  );

});