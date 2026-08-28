import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/current_user_provider.dart';
import '../../providers/user_villas_provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/active_villa_provider.dart';

class PersonalDashboardScreen extends ConsumerWidget {

  const PersonalDashboardScreen({
    super.key,
  });



  @override
  Widget build(
      BuildContext context,
      WidgetRef ref,
      ) {


    final user =
    ref.watch(currentUserProvider);


    final villas =
    ref.watch(userVillasProvider);


    return Scaffold(

      appBar: AppBar(

        title: const Text(
          "FlatLedger",
        ),

        actions: [

          IconButton(
            icon: const Icon(
              Icons.settings_outlined,
            ),

            tooltip: "Settings",

            onPressed: () {

              context.push(
                '/personal-settings',
              );

            },
          ),

        ],

      ),


      body: Padding(

        padding:
        const EdgeInsets.all(20),


        child: user.when(

          loading: () {

            return const Center(
              child:
              CircularProgressIndicator(),
            );

          },


          error: (error, stack) {

            return Center(
              child:
              Text(
                error.toString(),
              ),
            );

          },


          data: (profile) {


            if(profile == null){

              return const Center(
                child:
                Text(
                  "Profile not found",
                ),
              );

            }



            return Column(

              crossAxisAlignment:
              CrossAxisAlignment.start,


              children: [


                Text(

                  "Welcome ${profile.name}",

                  style:
                  const TextStyle(

                    fontSize:28,

                    fontWeight:
                    FontWeight.bold,

                  ),

                ),


                const SizedBox(
                  height:30,
                ),



                const Text(

                  "Your Villas",

                  style:
                  TextStyle(

                    fontSize:22,

                    fontWeight:
                    FontWeight.bold,

                  ),

                ),


                const SizedBox(
                  height:15,
                ),



                Expanded(

                  child:
                  villas.when(

                    loading:(){

                      return const Center(
                        child:
                        CircularProgressIndicator(),
                      );

                    },


                    error:(e,_){

                      return Center(
                        child:
                        Text(
                          e.toString(),
                        ),
                      );

                    },


                    data:(userVillas){


                      return Column(

                        children:[


                          Expanded(

                            child:

                            userVillas.isEmpty

                                ?

                            Center(

                              child: Column(

                                mainAxisAlignment:
                                MainAxisAlignment.center,

                                children:[

                                  const Icon(
                                    Icons.home_outlined,
                                    size:80,
                                  ),


                                  const SizedBox(height:20),


                                  const Text(
                                    "No villas yet",
                                  ),


                                ],

                              ),

                            )


                                :

                            ListView.builder(

                              itemCount:
                              userVillas.length,


                              itemBuilder:
                                  (context,index){


                                final item =
                                userVillas[index];


                                return Card(

                                  child:ListTile(

                                    leading:
                                    const CircleAvatar(
                                      child:
                                      Icon(Icons.home),
                                    ),


                                    title:
                                    Text(
                                      item.villa.name,
                                    ),


                                    subtitle:
                                    Text(
                                      item.role.name.toUpperCase(),
                                    ),


                                    trailing:
                                    const Icon(
                                      Icons.arrow_forward_ios,
                                    ),

                                    onTap: (){


                                      ref
                                          .read(
                                          activeVillaProvider.notifier
                                      )
                                          .state = item;


                                      context.push(
                                        '/villa-home',
                                      );


                                    },


                                  ),

                                );


                              },


                            ),


                          ),



                          const SizedBox(height:20),



                          SizedBox(

                            width:
                            double.infinity,


                            child:
                            ElevatedButton.icon(

                              icon:
                              const Icon(Icons.add),


                              label:
                              const Text(
                                "Create Villa",
                              ),


                              onPressed:(){

                                context.push(
                                  '/create-villa',
                                );

                              },


                            ),

                          ),



                          const SizedBox(height:10),



                          SizedBox(

                            width:
                            double.infinity,


                            child:
                            OutlinedButton.icon(

                              icon:
                              const Icon(Icons.link),


                              label:
                              const Text(
                                "Join Villa",
                              ),


                              onPressed:(){

                                context.push(
                                  '/join-villa',
                                );

                              },


                            ),

                          ),



                        ],

                      );


                    },

                  ),

                ),



              ],

            );

          },


        ),

      ),

    );

  }

}