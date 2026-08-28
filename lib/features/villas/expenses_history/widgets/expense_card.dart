import 'package:flutter/material.dart';
import '../../../../../models/expense_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../providers/current_user_provider.dart';


class ExpenseCard extends ConsumerWidget {

  final ExpenseModel expense;

  final VoidCallback onTap;


  const ExpenseCard({

    super.key,

    required this.expense,

    required this.onTap,

  });



  @override
  Widget build(
      BuildContext context,
      WidgetRef ref,
      ) {


    final payer =
    ref.watch(
      userByIdProvider(
        expense.paidBy,
      ),
    );


    return Card(

      child:

      InkWell(

        borderRadius:
        BorderRadius.circular(12),


        onTap:onTap,


        child:

        Padding(

          padding:
          const EdgeInsets.all(12),


          child:

          Row(

            children:[


              CircleAvatar(

                child:

                const Icon(
                  Icons.receipt_long,
                ),

              ),



              const SizedBox(
                width:18,
              ),




              Expanded(

                child:

                Column(

                  crossAxisAlignment:
                  CrossAxisAlignment.start,


                  children:[

                    Row(

                      children:[

                        Expanded(

                          child: Text(

                            expense.title,

                            style:

                            const TextStyle(

                              fontSize:18,

                              fontWeight:
                              FontWeight.bold,

                            ),

                          ),

                        ),


                        if(expense.isVoided)

                          Container(

                            padding:
                            const EdgeInsets.symmetric(
                              horizontal:8,
                              vertical:3,
                            ),

                            decoration:

                            BoxDecoration(

                              borderRadius:
                              BorderRadius.circular(8),

                              color:
                              Colors.red.withOpacity(.15),

                            ),

                            child:

                            const Text(

                              "REVOKED",

                              style:

                              TextStyle(

                                color:
                                Colors.red,

                                fontSize:11,

                                fontWeight:
                                FontWeight.bold,

                              ),

                            ),

                          ),

                      ],

                    ),



                    payer.when(

                      loading:()=>const Text(
                        "Loading payer...",
                      ),


                      error:(_,__)=>
                      const Text(
                        "Unknown payer",
                      ),


                      data:(user){

                        return Text(

                          "Paid by ${user?.name ?? "Unknown"}",

                          style:

                          TextStyle(

                            color:
                            Colors.grey.shade400,

                          ),

                        );

                      },


                    ),



                    const SizedBox(
                      height:2,
                    ),



                    Text(

                      "${expense.createdAt.day}/"
                          "${expense.createdAt.month}/"
                          "${expense.createdAt.year}",

                      style:

                      TextStyle(

                        color:
                        Colors.grey.shade500,

                        fontSize:12,

                      ),

                    ),

                  ],

                ),

              ),




              Column(

                children:[


                  Text(

                    "₹${expense.amount.toStringAsFixed(0)}",

                    style:

                    TextStyle(

                      fontSize:18,

                      fontWeight:
                      FontWeight.bold,

                      color:

                      expense.isVoided

                          ? Colors.red

                          : null,

                    ),

                  ),



                  const SizedBox(
                    height:8,
                  ),



                  const Icon(

                    Icons.arrow_forward_ios,

                    size:16,

                  ),



                ],

              ),


            ],

          ),

        ),

      ),

    );

  }

}