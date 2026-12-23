import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_villa_model.dart';
import 'villa_provider.dart';

final userVillasProvider = StreamProvider<List<UserVillaModel>>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    return Stream.value([]);
  }

  return ref.read(villaRepositoryProvider).watchUserVillas();
});
