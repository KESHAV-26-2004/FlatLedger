import '../models/balance_model.dart';
import '../models/obligation_model.dart';


class BalanceService {


  VillaBalanceSummary calculateBalance({

    required String currentUserId,

    required List<ObligationModel> obligations,

  }) {



    final Map<String,double> owesMe = {};

    final Map<String,double> iOwe = {};




    for(final obligation in obligations){


      if (obligation.status == ObligationStatus.settled ||
          obligation.status == ObligationStatus.voided ||
          obligation.status == ObligationStatus.offset ||
          obligation.status == ObligationStatus.cancelled) {
        continue;
      }



      // Someone owes current user

      if(obligation.toUserId == currentUserId){


        owesMe[obligation.fromUserId] =
            (owesMe[obligation.fromUserId] ?? 0.0)
                +
                obligation.remainingAmount;


      }



      // Current user owes someone

      if(obligation.fromUserId == currentUserId){


        iOwe[obligation.toUserId] =
            (iOwe[obligation.toUserId] ?? 0.0)
                +
                obligation.remainingAmount;


      }


    }





    final peopleWhoOweMe =
    owesMe.entries.map((entry){


      return PersonBalanceModel(

        userId:
        entry.key,


        owesMe:
        entry.value,


        iOwe:
        0.0,

      );


    }).toList();






    final peopleIOwe =
    iOwe.entries.map((entry){


      return PersonBalanceModel(

        userId:
        entry.key,


        owesMe:
        0.0,


        iOwe:
        entry.value,

      );


    }).toList();



    final double totalReceive =
    owesMe.values.isEmpty
        ? 0.0
        : owesMe.values.reduce(
          (a,b)=>a+b,
    );


    final double totalOwe =
    iOwe.values.isEmpty
        ? 0.0
        : iOwe.values.reduce(
          (a,b)=>a+b,
    );


    return VillaBalanceSummary(

      currentUserId:
      currentUserId,


      peopleWhoOweMe:
      peopleWhoOweMe,


      peopleIOwe:
      peopleIOwe,


      netBalance: totalReceive-totalOwe,

    );


  }


}