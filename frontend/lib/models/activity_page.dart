import 'activity_model.dart';

class ActivityPage {
  final List<ActivityModel> activities;
  final String? lastDocument;

  const ActivityPage({
    required this.activities,
    required this.lastDocument,
  });
}
