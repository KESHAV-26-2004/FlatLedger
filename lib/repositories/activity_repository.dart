import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/activity_model.dart';
import '../models/activity_page.dart';
import '../services/activity_service.dart';

class ActivityRepository {
  final ActivityService service;

  ActivityRepository({
    required this.service,
  });

  Future<String> createActivity(
      ActivityModel activity,
      ) {
    return service.createActivity(
      activity,
    );
  }

  Future<ActivityPage> getVillaActivities({
    required String villaId,
    DocumentSnapshot? lastDocument,
    int limit = 15,
  }) {
    return service.getVillaActivities(
      villaId: villaId,
      lastDocument: lastDocument,
      limit: limit,
    );
  }

  Stream<List<ActivityModel>> watchVillaActivities({
    required String villaId,
    int limit = 15,
  }) {
    return service.watchVillaActivities(
      villaId: villaId,
      limit: limit,
    );
  }
}