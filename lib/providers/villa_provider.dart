import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/villa_service.dart';
import '../repositories/villa_repository.dart';



final villaServiceProvider =
Provider<VillaService>((ref){

  return VillaService();

});



final villaRepositoryProvider =
Provider<VillaRepository>((ref){

  return VillaRepository(
    ref.read(villaServiceProvider),
  );

});