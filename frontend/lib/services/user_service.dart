import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import 'api_client.dart';

class UserService {
  final ApiClient _api;
  final Map<String, UserModel> _profileCache = {};
  String? _cacheOwnerUid;

  UserService({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  void _syncOwner() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && _cacheOwnerUid != null && _cacheOwnerUid != uid) {
      _profileCache.clear();
    }
    _cacheOwnerUid = uid;
  }

  void seedProfiles(Iterable<UserModel> users) {
    _syncOwner();
    for (final user in users) {
      if (user.id.isNotEmpty) {
        _profileCache[user.id] = user;
      }
    }
  }

  void clearCache() {
    _profileCache.clear();
    _cacheOwnerUid = null;
  }

  Future<UserModel?> getUserProfile(String uid) async {
    _syncOwner();
    final cached = _profileCache[uid];
    if (cached != null) return cached;

    final res = await _api.get('/users/$uid');
    final raw = res['user'];
    if (raw is! Map<String, dynamic>) return null;
    final user = UserModel.fromMap(raw, raw['id'] as String? ?? uid);
    _profileCache[uid] = user;
    return user;
  }

  Future<UserModel?> getCurrentUserProfile() async {
    _syncOwner();
    final res = await _api.get('/me');
    final raw = res['user'];
    if (raw is! Map<String, dynamic>) return null;
    final user = UserModel.fromMap(raw, raw['id'] as String? ?? '');
    if (user.id.isNotEmpty) {
      _profileCache[user.id] = user;
    }
    return user;
  }

  Future<void> createUserProfile(UserModel user) async {
    final res = await _api.post(
      '/users/profile',
      body: {'name': user.name},
    );
    final raw = res['user'];
    if (raw is Map<String, dynamic>) {
      final saved = UserModel.fromMap(raw, raw['id'] as String? ?? user.id);
      _profileCache[saved.id] = saved;
    }
  }

  Future<void> updateUserProfile({
    required String uid,
    String? name,
    String? photoUrl,
    bool updatePhotoUrl = false,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (updatePhotoUrl) body['photoUrl'] = photoUrl;

    final res = await _api.patch(
      '/users/profile',
      body: body,
    );
    final raw = res['user'];
    if (raw is Map<String, dynamic>) {
      final updated = UserModel.fromMap(raw, raw['id'] as String? ?? uid);
      _profileCache[updated.id] = updated;
    } else {
      _profileCache.remove(uid);
    }
  }

  Future<void> deleteAccount() async {
    await _api.delete('/me');
    clearCache();
  }
}
