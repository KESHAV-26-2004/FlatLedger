import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/refresh_provider.dart';
import '../../../providers/active_villa_provider.dart';
import '../../../providers/balance_provider.dart';
import 'widgets/villa_header.dart';
import 'widgets/balance_card.dart';
import 'widgets/quick_actions.dart';
import 'widgets/people_balance_section.dart';
import 'widgets/activity_section.dart';



class VillaHomeScreen extends ConsumerWidget {

  const VillaHomeScreen({
    super.key,
  });



  @override
  Widget build(
      BuildContext context,
      WidgetRef ref,
      ) {


    final activeVilla =
    ref.watch(activeVillaProvider);



    if(activeVilla == null){

      return const Scaffold(

        body:
        Center(

          child:
          Text(
            "No villa selected",
          ),

        ),

      );

    }

    final balance =
    ref.watch(
      villaBalanceProvider(
        activeVilla.villa.id,
      ),
    );


    return SafeArea(

        child:

          RefreshIndicator(
              onRefresh: () async {
            ref
                .read(appRefreshProvider)
                .refreshVilla(
              activeVilla.villa.id,
            );
          },

          child: SingleChildScrollView(
          physics:
          const AlwaysScrollableScrollPhysics(),

          padding:
          const EdgeInsets.all(20),


          child:

          Column(

            crossAxisAlignment:
            CrossAxisAlignment.start,


            children:[


              VillaHeader(
                userVilla: activeVilla,
              ),



              const SizedBox(
                height:20,
              ),



              balance.when(

                loading: (){

                  return const Center(
                    child:
                    CircularProgressIndicator(),
                  );

                },


                error:(e,_){

                  return Text(
                    e.toString(),
                  );

                },


                data:(summary){

                  return BalanceCard(
                    summary: summary,
                  );

                },

              ),



              const SizedBox(
                height:20,
              ),



              QuickActions(
                villaId: activeVilla.villa.id,
              ),



              const SizedBox(
                height:25,
              ),



              balance.when(

                loading:(){

                  return const SizedBox();

                },


                error:(e,_){

                  return Text(
                    e.toString(),
                  );

                },


                data:(summary){

                  return PeopleBalanceSection(
                    summary: summary,
                  );

                },

              ),



              const SizedBox(
                height:25,
              ),

              ActivitySection(
                villaId: activeVilla.villa.id,
              ),

            ],

          ),

        ),

      ),

    );

  }

}