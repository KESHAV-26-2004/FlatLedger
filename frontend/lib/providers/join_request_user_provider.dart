import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';
import 'auth_provider.dart';

final joinRequestUserProvider =
FutureProvider.family<UserModel?, String>((ref, userId) async {
  return ref
      .read(userRepositoryProvider)
      .getUserProfile(userId);
});