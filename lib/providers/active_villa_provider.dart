import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_villa_model.dart';


final activeVillaProvider =
NotifierProvider<ActiveVillaNotifier, UserVillaModel?>(
  ActiveVillaNotifier.new,
);



class ActiveVillaNotifier
    extends Notifier<UserVillaModel?> {


  @override
  UserVillaModel? build() {

    return null;

  }



  void selectVilla(
      UserVillaModel villa,
      ){

    state = villa;

  }



  void clearVilla(){

    state = null;

  }

}