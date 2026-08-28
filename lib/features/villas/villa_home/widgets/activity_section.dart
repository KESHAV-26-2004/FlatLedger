import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../models/activity_model.dart';
import '../../../../providers/activity_provider.dart';
import '../../../../providers/villa_navigation_provider.dart';

class ActivitySection extends ConsumerStatefulWidget {

  final String villaId;

  const ActivitySection({
    super.key,
    required this.villaId,
  });

  @override
  ConsumerState<ActivitySection> createState() =>
      _ActivitySectionState();
}


class _ActivitySectionState
    extends ConsumerState<ActivitySection> {

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      ref
          .read(homeActivityProvider.notifier)
          .watchRealtime(widget.villaId);
    });
  }


  @override
  void didUpdateWidget(
      covariant ActivitySection oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.villaId != widget.villaId) {
      ref
          .read(homeActivityProvider.notifier)
          .watchRealtime(widget.villaId);
    }
  }


  @override
  Widget build(BuildContext context) {

    final activityState =
    ref.watch(homeActivityProvider);

    final activities =
    activityState.activities
        .take(4)
        .toList();

    return Column(

      crossAxisAlignment:
      CrossAxisAlignment.start,

      children: [

        Row(

          children: [

            const Expanded(
              child: Text(
                "RECENT ACTIVITY",
                style: TextStyle(
                  letterSpacing: 2,
                ),
              ),
            ),

            if(activities.isNotEmpty)

              TextButton(
                onPressed: () {
                  ref
                      .read(villaNavigationProvider.notifier)
                      .setIndex(2);
                },
                child: const Text(
                  "View all",
                ),
              ),

          ],
        ),

        const SizedBox(
          height: 10,
        ),

        if(activityState.loading &&
            activities.isEmpty)

          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child:
                CircularProgressIndicator(),
              ),
            ),
          )

        else if(activities.isEmpty)

          const Card(

            child: ListTile(

              leading: Icon(
                Icons.history,
              ),

              title: Text(
                "No activity yet",
              ),

              subtitle: Text(
                "Expenses and payments will appear here",
              ),

            ),
          )

        else

          Card(

            child: Column(

              children: [

                for(
                int i = 0;
                i < activities.length;
                i++
                )

                  _ActivityTile(
                    activity:
                    activities[i],

                    showDivider:
                    i < activities.length - 1,
                  ),

              ],
            ),
          ),
      ],
    );
  }
}


class _ActivityTile
    extends StatelessWidget {

  final ActivityModel activity;

  final bool showDivider;

  const _ActivityTile({

    required this.activity,

    required this.showDivider,

  });


  @override
  Widget build(BuildContext context) {

    return Column(

      children: [

        ListTile(

          leading: CircleAvatar(

            child: Icon(
              _activityIcon(
                activity.type,
              ),
            ),

          ),

          title: Text(
            activity.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          subtitle: Text(
            activity.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          trailing:
          activity.amount != null
              ? Text(
            "₹${activity.amount!.toStringAsFixed(0)}",
          )
              : null,

        ),

        if(showDivider)

          const Divider(
            height: 1,
            indent: 72,
          ),

      ],
    );
  }


  IconData _activityIcon(
      ActivityType type,
      ) {
    switch (type) {
      case ActivityType.expenseCreated:
        return Icons.receipt_long_outlined;

      case ActivityType.expenseVoided:
        return Icons.receipt_long_outlined;

      case ActivityType.paymentCreated:
        return Icons.payments_outlined;
    }
  }
}