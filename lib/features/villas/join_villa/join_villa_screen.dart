// Screen for joining an existing villa.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/app_logger.dart';
import '../../../providers/join_action_provider.dart';

class JoinVillaScreen extends ConsumerStatefulWidget {


  const JoinVillaScreen({
    super.key,
  });



  @override
  ConsumerState<JoinVillaScreen> createState() =>
      _JoinVillaScreenState();


}



class _JoinVillaScreenState
    extends ConsumerState<JoinVillaScreen> {


  final codeController =
  TextEditingController();


  bool loading = false;



  Future<void> joinVilla() async {


    final code =
    codeController.text
        .trim()
        .toUpperCase();



    if(code.isEmpty){

      ScaffoldMessenger.of(context)
          .showSnackBar(

        const SnackBar(
          content:
          Text(
            "Enter invitation code",
          ),
        ),

      );

      return;

    }



    setState(() {

      loading=true;

    });



    try {


      await ref
          .read(joinActionProvider)
          .joinVilla(
        code,
      );


      ScaffoldMessenger.of(context)
          .showSnackBar(

        const SnackBar(
          content:
          Text(
            "Join request sent",
          ),
        ),

      );

      context.pop();

    }
    catch(e, stack){
      AppLogger.error(
        "Join villa failed in UI",
        e,
        stack,
      );


      ScaffoldMessenger.of(context)
          .showSnackBar(

        const SnackBar(
          content:
          Text(
            "Unable to send join request. Please try again.",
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
          "Join Villa",
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              const Text(
                "Enter Invitation Code",
                style: TextStyle(
                  fontSize: 26,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),
              const SizedBox(
                height: 30,
              ),
              TextField(
                controller: codeController,
                textCapitalization:
                TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: "Invitation Code",
                  hintText: "Example: T2TFQE",
                  border:
                  OutlineInputBorder(),
                ),
              ),
              const SizedBox(
                height: 30,
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(
                    Icons.login,
                  ),
                  label: loading
                      ? const CircularProgressIndicator()
                      : const Text(
                    "Join Villa",
                  ),
                  onPressed:
                  loading
                      ? null
                      : joinVilla,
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

    codeController.dispose();

    super.dispose();

  }


}