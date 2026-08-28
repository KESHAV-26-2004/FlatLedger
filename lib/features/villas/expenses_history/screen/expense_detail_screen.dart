import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/expense_model.dart';
import '../../../../providers/current_user_provider.dart';
import '../../../../providers/expense_split_provider.dart';
import '../../../../providers/expense_revoke_provider.dart';

class ExpenseDetailScreen extends ConsumerWidget {
  final ExpenseModel expense;

  const ExpenseDetailScreen({
    super.key,
    required this.expense,
  });

  @override
  Widget build(
      BuildContext context,
      WidgetRef ref,
      ) {

    final currentUser =
    ref.watch(currentUserProvider);

    final splits =
    ref.watch(
      expenseSplitsProvider(
        expense.id,
      ),
    );

    return currentUser.when(

      loading:()=>const Scaffold(
        body:Center(
          child:CircularProgressIndicator(),
        ),
      ),

      error:(e,_)=>
          Scaffold(
            body:Center(
              child:Text(e.toString()),
            ),
          ),

      data:(user){

        if(user == null){

          return const Scaffold(
            body:Center(
              child:Text(
                "User not found",
              ),
            ),
          );

        }

        final currentUserId = user.id;

        return Scaffold(

          appBar:AppBar(
            title:const Text(
              "Expense Details",
            ),
          ),

          body:SingleChildScrollView(

            padding:
            const EdgeInsets.all(20),

            child:Column(

              crossAxisAlignment:
              CrossAxisAlignment.start,

              children:[

                Container(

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

                  child:Column(

                    children:[

                      Text(

                        expense.title,

                        style:

                        const TextStyle(

                          fontSize:28,

                          fontWeight:
                          FontWeight.bold,

                        ),

                      ),

                      const SizedBox(
                        height:10,
                      ),

                      Text(

                        "₹${expense.amount.toStringAsFixed(0)}",

                        style:

                        const TextStyle(

                          fontSize:40,

                          fontWeight:
                          FontWeight.bold,

                        ),

                      ),

                      if(expense.isVoided)

                        const Padding(

                          padding:
                          EdgeInsets.only(
                            top:10,
                          ),

                          child:

                          Text(

                            "EXPENSE REVOKED",

                            style:

                            TextStyle(

                              color:
                              Colors.red,

                              fontWeight:
                              FontWeight.bold,

                              fontSize:16,

                            ),

                          ),

                        ),

                      const SizedBox(
                        height:10,
                      ),

                      Consumer(

                        builder:(context,ref,child){

                          final payer =
                          ref.watch(
                            userByIdProvider(
                              expense.paidBy,
                            ),
                          );

                          return payer.when(

                            loading:()=>const Text(
                              "Loading payer...",
                            ),

                            error:(_,__)=>
                            const Text(
                              "Unknown",
                            ),

                            data:(profile){

                              return Text(

                                "Paid by ${profile?.name ?? "Unknown"}",

                                style:

                                const TextStyle(

                                  color:
                                  Colors.grey,

                                ),

                              );

                            },

                          );

                        },

                      ),

                    ],

                  ),

                ),

                const SizedBox(
                  height:25,
                ),

                const Text(

                  "SPLIT DETAILS",

                  style:

                  TextStyle(

                    fontSize:20,

                    fontWeight:
                    FontWeight.bold,

                  ),

                ),

                const SizedBox(
                  height:10,
                ),

                splits.when(

                  loading:()=>const CircularProgressIndicator(),

                  error:(e,_)=>
                      Text(
                        e.toString(),
                      ),

                  data:(list){

                    return Card(

                      child:Column(

                        children:

                        list.map((split){

                          return ListTile(

                            title:

                            Consumer(

                              builder:(context,ref,child){

                                final profile =
                                ref.watch(
                                  userByIdProvider(
                                    split.userId,
                                  ),
                                );

                                return profile.when(

                                  loading:()=>const Text(
                                    "Loading...",
                                  ),

                                  error:(_,__)=>
                                      Text(
                                        split.userId,
                                      ),

                                  data:(user){

                                    return Text(
                                      user?.name ?? "Unknown",
                                    );

                                  },

                                );

                              },

                            ),

                            trailing:

                            Text(

                              "₹${split.amount.toStringAsFixed(0)}",

                              style:

                              const TextStyle(

                                fontWeight:
                                FontWeight.bold,

                              ),

                            ),

                          );

                        }).toList(),

                      ),

                    );

                  },

                ),

                const SizedBox(
                  height:25,
                ),

                Card(

                  child:ListTile(

                    leading:

                    Icon(

                      currentUserId == expense.paidBy

                          ?

                      Icons.account_balance_wallet

                          :

                      Icons.people,

                    ),

                    title:

                    Text(

                      currentUserId == expense.paidBy

                          ?

                      "You paid this expense"

                          :

                      "You are involved",

                    ),

                  ),

                ),

                const SizedBox(
                  height:25,
                ),

                if(
                currentUserId == expense.createdBy &&
                    !expense.isVoided
                )

                  SizedBox(

                    width:
                    double.infinity,

                    child:

                    ElevatedButton.icon(

                      style:

                      ElevatedButton.styleFrom(

                        backgroundColor:
                        Colors.red,

                      ),

                      icon:

                      const Icon(
                        Icons.delete,
                      ),

                      label:

                      const Text(
                        "Revoke Expense",
                      ),


                      onPressed:() async {


                        final confirm =
                        await showDialog<bool>(

                          context:context,

                          builder:(context){

                            return AlertDialog(

                              title:
                              const Text(
                                  "Revoke Expense?"
                              ),

                              content:
                              const Text(
                                  "This will reverse payments and cancel obligations related to this expense."
                              ),

                              actions:[


                                TextButton(

                                  onPressed:(){

                                    Navigator.pop(
                                      context,
                                      false,
                                    );

                                  },

                                  child:
                                  const Text(
                                    "Cancel",
                                  ),

                                ),


                                TextButton(

                                  onPressed:(){

                                    Navigator.pop(
                                      context,
                                      true,
                                    );

                                  },

                                  child:
                                  const Text(
                                    "Revoke",
                                  ),

                                ),


                              ],

                            );

                          },

                        );



                        if(confirm != true){

                          return;

                        }



                        await ref
                            .read(expenseRevokeProvider)
                            .revokeExpense(

                          expenseId:
                          expense.id,

                          userId:
                          currentUserId,

                          villaId:
                          expense.villaId,

                        );



                        if(context.mounted){

                          Navigator.pop(context);

                        }


                      },

                    ),

                  ),

              ],

            ),

          ),

        );

      },

    );

  }

}