import '../models/role.dart';
import '../models/user_villa_model.dart';
import '../models/villa_model.dart';
import 'api_client.dart';

class VillaService {
  final ApiClient _api;

  VillaService({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  List<UserVillaModel> _parseUserVillas(Map<String, dynamic> res) {
    final list = res['villas'];
    if (list is! List) return [];

    return list.whereType<Map<String, dynamic>>().map((item) {
      final rawVilla = item['villa'] as Map<String, dynamic>;
      final villa = VillaModel.fromMap(rawVilla, rawVilla['id'] as String? ?? '');
      final roleName = item['role'] as String? ?? 'member';
      final role = VillaRole.values.firstWhere(
        (r) => r.name == roleName,
        orElse: () => VillaRole.member,
      );
      final memberCount = (item['memberCount'] as num?)?.toInt();
      return UserVillaModel(
        villa: villa,
        role: role,
        memberCount: memberCount,
      );
    }).toList();
  }

  Future<List<UserVillaModel>> getUserVillas() async {
    final res = await _api.get('/villas', persist: true);
    return _parseUserVillas(res);
  }

  Stream<List<UserVillaModel>> watchUserVillas() async* {
    final rawCached = await _api.getCached('/villas');
    List<UserVillaModel>? cached;
    if (rawCached != null) {
      cached = _parseUserVillas(rawCached);
      yield cached;
    }

    try {
      final live = await getUserVillas();
      yield live;
    } catch (_) {
      if (cached == null) rethrow;
    }
  }

  Future<VillaModel?> getVillaById(String villaId) async {
    final villas = await getUserVillas();
    for (final uv in villas) {
      if (uv.villa.id == villaId) return uv.villa;
    }
    return null;
  }

  Future<String> createVilla(VillaModel villa) async {
    final res = await _api.post(
      '/villas',
      body: {
        'name': villa.name,
        'address': villa.address,
        if (villa.imageUrl != null) 'imageUrl': villa.imageUrl,
      },
    );
    final rawVilla = res['villa'] as Map<String, dynamic>?;
    return (rawVilla?['id'] as String?) ?? '';
  }

  Future<void> updateVillaName({
    required String villaId,
    required String name,
  }) async {
    await _api.patch(
      '/villas/$villaId',
      body: {'name': name},
    );
  }

  Future<void> updateVillaIcon({
    required String villaId,
    required String? imageUrl,
  }) async {
    await _api.patch(
      '/villas/$villaId',
      body: {'imageUrl': imageUrl},
    );
  }

  Future<Map<String, dynamic>> requestVillaDeletion(String villaId) async {
    return _api.post('/villas/$villaId/delete-request');
  }

  Future<Map<String, dynamic>> respondVillaDeletion({
    required String villaId,
    required String action,
  }) async {
    return _api.post(
      '/villas/$villaId/delete-request/respond',
      body: {'action': action},
    );
  }

  Future<void> cancelVillaDeletion(String villaId) async {
    await _api.delete('/villas/$villaId/delete-request');
  }

  Future<Map<String, dynamic>> confirmVillaDeletion(String villaId) async {
    return _api.post('/villas/$villaId/delete-request/confirm');
  }
}
