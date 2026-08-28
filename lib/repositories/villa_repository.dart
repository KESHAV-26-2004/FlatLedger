import '../models/villa_model.dart';
import '../services/villa_service.dart';



class VillaRepository {


  final VillaService _service;


  VillaRepository(
      this._service,
      );



  Future<VillaModel?> getVillaById(
      String villaId,
      ){

    return _service.getVillaById(
      villaId,
    );

  }

  Future<String> createVilla(
      VillaModel villa,
      ){

    return _service.createVilla(
      villa,
    );

  }
}