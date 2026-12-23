import '../models/payment_model.dart';
import '../models/person_obligation_model.dart';
import '../providers/refresh_provider.dart';
import '../repositories/payment_repository.dart';
import '../repositories/obligation_repository.dart';
import '../models/activity_model.dart';
import '../repositories/activity_repository.dart';
import '../repositories/user_repository.dart';

class PaymentService {


  final PaymentRepository paymentRepository;

  final UserRepository userRepository;

  final ObligationRepository obligationRepository;

  final ActivityRepository activityRepository;

  final AppRefresh appRefresh;

  PaymentService({

    required this.paymentRepository,

    required this.obligationRepository,

    required this.activityRepository,

    required this.userRepository,

    required this.appRefresh,

  });

  Future<void> makePayment({


    required String villaId,


    required List<PersonObligationModel> obligations,


    required String fromUserId,


    required String toUserId,


    required double amount,


  }) async {

    final now = DateTime.now();

    double remainingPayment = amount;



    final Map<String,double> allocations = {};





    // oldest obligations first

    for(final obligation in obligations){


      if(remainingPayment <= 0){

        break;

      }

      if (obligation.villaId != villaId ||
          obligation.fromUserId != fromUserId ||
          obligation.toUserId != toUserId) {
        continue;
      }




      final payAmount =

      remainingPayment >= obligation.remainingAmount

          ?

      obligation.remainingAmount

          :

      remainingPayment;





      allocations[obligation.id] = payAmount;




      final newRemaining =

          obligation.remainingAmount - payAmount;





      final status =

      newRemaining <= 0

          ?

      "settled"

          :

      "partial";





      await obligationRepository

          .updateObligationPayment(


        id:

        obligation.id,



        remainingAmount:

        newRemaining < 0

            ?

        0

            :

        newRemaining,



        status:

        status,



      );

      remainingPayment -= payAmount;

    }







    final payment = PaymentModel(


      id:"",



      villaId:

      villaId,



      fromUserId:

      fromUserId,



      toUserId:

      toUserId,



      amount:

      amount,



      obligationAllocations:

      allocations,



      createdAt: now,



    );







    final paymentId =
    await paymentRepository.createPayment(
      payment,
    );

    final payer =
    await userRepository.getUserProfile(
      fromUserId,
    );

    final receiver =
    await userRepository.getUserProfile(
      toUserId,
    );

    final payerName =
        payer?.name ?? "User";

    final receiverName =
        receiver?.name ?? "User";


    await activityRepository.createActivity(

      ActivityModel(

        id:"",

        villaId:
        villaId,

        userId:
        fromUserId,

        type:
        ActivityType.paymentCreated,

        title:
        "Payment made",

        description:
        "$payerName paid $receiverName",

        amount:
        amount,

        referenceId:
        paymentId,

        actorName:
        payerName,

        otherUserName:
        receiverName,

        createdAt:
        now,

      ),

    );

    // =========================================================
    // REFRESH DEPENDENT DATA
    // =========================================================

    appRefresh.afterPaymentCreated(
      villaId: villaId,
      fromUserId: fromUserId,
      toUserId: toUserId,
    );

  }


}