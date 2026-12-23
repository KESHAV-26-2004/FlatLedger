import 'villa_model.dart';
import 'role.dart';


class UserVillaModel {

  final VillaModel villa;

  final VillaRole role;

  final int? memberCount;


  const UserVillaModel({

    required this.villa,

    required this.role,

    this.memberCount,

  });

}