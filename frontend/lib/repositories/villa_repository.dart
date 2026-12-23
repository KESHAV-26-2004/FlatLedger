import '../models/user_villa_model.dart';
import '../models/villa_model.dart';
import '../services/villa_service.dart';

class VillaRepository {
  final VillaService _service;

  VillaRepository(this._service);

  Future<List<UserVillaModel>> getUserVillas() {
    return _service.getUserVillas();
  }

  Stream<List<UserVillaModel>> watchUserVillas() {
    return _service.watchUserVillas();
  }

  Future<VillaModel?> getVillaById(String villaId) {
    return _service.getVillaById(villaId);
  }

  Future<String> createVilla(VillaModel villa) {
    return _service.createVilla(villa);
  }

  Future<void> updateVillaName({
    required String villaId,
    required String name,
  }) {
    return _service.updateVillaName(
      villaId: villaId,
      name: name,
    );
  }

  Future<void> updateVillaIcon({
    required String villaId,
    required String? imageUrl,
  }) {
    return _service.updateVillaIcon(
      villaId: villaId,
      imageUrl: imageUrl,
    );
  }

  Future<Map<String, dynamic>> requestVillaDeletion(String villaId) {
    return _service.requestVillaDeletion(villaId);
  }

  Future<Map<String, dynamic>> respondVillaDeletion({
    required String villaId,
    required String action,
  }) {
    return _service.respondVillaDeletion(
      villaId: villaId,
      action: action,
    );
  }

  Future<void> cancelVillaDeletion(String villaId) {
    return _service.cancelVillaDeletion(villaId);
  }

  Future<Map<String, dynamic>> confirmVillaDeletion(String villaId) {
    return _service.confirmVillaDeletion(villaId);
  }
}
