import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/activity_model.dart';
import '../models/activity_page.dart';

class ActivityService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  Future<String> createActivity(
      ActivityModel activity,
      ) async {
    final doc = await _firestore
        .collection("activities")
        .add(activity.toMap());

    return doc.id;
  }

  // ============================================================
  // PAGINATED ACTIVITY HISTORY
  // ============================================================

  Future<ActivityPage> getVillaActivities({
    required String villaId,
    DocumentSnapshot? lastDocument,
    int limit = 15,
  }) async {
    Query query = _firestore
        .collection("activities")
        .where(
      "villaId",
      isEqualTo: villaId,
    )
        .orderBy(
      "createdAt",
      descending: true,
    )
        .limit(limit);

    if (lastDocument != null) {
      query = query.startAfterDocument(
        lastDocument,
      );
    }

    final snapshot = await query.get();

    final activities = snapshot.docs.map((doc) {
      return ActivityModel.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    }).toList();

    return ActivityPage(
      activities: activities,
      lastDocument: snapshot.docs.isNotEmpty
          ? snapshot.docs.last
          : null,
    );
  }

  // ============================================================
  // HOME REALTIME ACTIVITY
  // ============================================================

  Stream<List<ActivityModel>> watchVillaActivities({
    required String villaId,
    int limit = 15,
  }) {
    return _firestore
        .collection("activities")
        .where(
      "villaId",
      isEqualTo: villaId,
    )
        .orderBy(
      "createdAt",
      descending: true,
    )
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return ActivityModel.fromMap(
          doc.data(),
          doc.id,
        );
      }).toList();
    });
  }
}