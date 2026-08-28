import '../models/balance_model.dart';

import '../repositories/obligation_repository.dart';

import '../services/balance_service.dart';



class BalanceRepository {


  final ObligationRepository _obligationRepository;


  final BalanceService _balanceService;



  BalanceRepository({

    required ObligationRepository obligationRepository,

    required BalanceService balanceService,

  })
      :
        _obligationRepository =
            obligationRepository,

        _balanceService =
            balanceService;



  Future<VillaBalanceSummary> getVillaBalance({

    required String villaId,

    required String userId,

  }) async {



    final obligations =
    await _obligationRepository
        .getVillaObligations(
      villaId,
    );



    return _balanceService
        .calculateBalance(

      currentUserId:
      userId,


      obligations:
      obligations,

    );


  }

  Stream<VillaBalanceSummary> watchVillaBalance({
    required String villaId,
    required String userId,
  }) {
    return _obligationRepository
        .watchVillaObligations(villaId)
        .map(
          (obligations) {
        return _balanceService.calculateBalance(
          currentUserId: userId,
          obligations: obligations,
        );
      },
    );
  }


}