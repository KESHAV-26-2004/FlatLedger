// Screen for creating a new villa.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_logger.dart';
import '../../../providers/villa_action_provider.dart';
import '../../../providers/user_villas_provider.dart';
import '../../../providers/membership_provider.dart';

class CreateVillaScreen extends ConsumerStatefulWidget {

  const CreateVillaScreen({
    super.key,
  });


  @override
  ConsumerState<CreateVillaScreen> createState() =>
      _CreateVillaScreenState();

}



class _CreateVillaScreenState
    extends ConsumerState<CreateVillaScreen> {


  final nameController =
  TextEditingController();


  final addressController =
  TextEditingController();


  bool loading = false;



  Future<void> createVilla() async {


    final name =
    nameController.text.trim();


    final address =
    addressController.text.trim();



    if(name.isEmpty || address.isEmpty){

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content:
          Text(
            "Fill all fields",
          ),
        ),
      );

      return;

    }



    final user =
        FirebaseAuth.instance.currentUser;



    if(user == null){
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Please log in again.",
          ),
        ),
      );
      return;

    }



    setState(() {

      loading = true;

    });



    try {


      await ref
          .read(villaActionProvider)
          .createVilla(

        name:name,

        address:address,

        userId:user.uid,

      );



      // refresh villa list

      ref.invalidate(
        userMembershipProvider,
      );


      ref.invalidate(
        userVillasProvider,
      );


      if(!mounted) return;

      context.pop();

    }
    catch(e, stack){
      AppLogger.error(
        "Create villa failed in UI",
        e,
        stack,
      );


      if(!mounted) return;


      ScaffoldMessenger.of(context)
          .showSnackBar(

        const SnackBar(
          content:
          Text(
            "Unable to create villa. Please try again.",
          ),
        ),

      );


    }
    finally{


      if(mounted){

        setState(() {

          loading=false;

        });

      }


    }



  }




  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Create Villa",
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: "Villa Name",
                ),
              ),
              const SizedBox(
                height: 20,
              ),
              TextField(
                controller: addressController,
                decoration: const InputDecoration(
                  labelText: "Address",
                ),
              ),
              const SizedBox(
                height: 40,
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed:
                  loading
                      ? null
                      : createVilla,
                  child: loading
                      ? const CircularProgressIndicator()
                      : const Text(
                    "Create Villa",
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }



  @override
  void dispose(){

    nameController.dispose();

    addressController.dispose();

    super.dispose();

  }

}