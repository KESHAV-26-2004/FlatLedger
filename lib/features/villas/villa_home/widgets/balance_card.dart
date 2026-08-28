import 'package:flutter/material.dart';
import '../../../../../models/balance_model.dart';


class BalanceCard extends StatelessWidget {

  final VillaBalanceSummary summary;


  const BalanceCard({

    super.key,

    required this.summary,

  });



  @override
  Widget build(BuildContext context) {


    return Container(

      width:
      double.infinity,


      padding:
      const EdgeInsets.all(25),


      decoration:
      BoxDecoration(

        borderRadius:
        BorderRadius.circular(20),

        color:
        Theme.of(context)
            .colorScheme
            .surfaceContainerHighest,

      ),


      child:
      Column(

        children:[


          Text(

            "YOUR BALANCE",

            style:
            TextStyle(

              letterSpacing:2,

              color:
              Colors.grey.shade500,

            ),

          ),



          const SizedBox(
            height:15,
          ),



          Text(

            "₹${summary.netBalance.abs().toStringAsFixed(0)}",

            style:
            TextStyle(

              fontSize:40,

              fontWeight:
              FontWeight.bold,

              color:

              summary.netBalance >= 0
                  ? Colors.greenAccent
                  : Colors.redAccent,

            ),

          ),



          const SizedBox(
            height:10,
          ),



          Text(

            summary.netBalance >= 0
                ? "You will receive"
                : "You have to pay",

            style:
            TextStyle(

              color:
              Colors.grey.shade400,

            ),

          ),


        ],

      ),

    );


  }

}