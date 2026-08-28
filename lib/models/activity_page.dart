import 'package:cloud_firestore/cloud_firestore.dart';
import 'activity_model.dart';


class ActivityPage {


  final List<ActivityModel> activities;


  final DocumentSnapshot? lastDocument;


  const ActivityPage({

    required this.activities,

    required this.lastDocument,

  });


}