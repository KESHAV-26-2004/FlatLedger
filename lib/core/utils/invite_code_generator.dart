import 'dart:math';


class InviteCodeGenerator {


  static String generate(){


    const chars =
        "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";


    final random =
    Random();



    return List.generate(
      6,
          (index){

        return chars[
        random.nextInt(
          chars.length,
        )
        ];

      },
    ).join();


  }

}