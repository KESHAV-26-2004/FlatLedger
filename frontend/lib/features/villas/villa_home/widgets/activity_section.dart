import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../../models/activity_model.dart';
import '../../../../providers/activity_provider.dart';
import '../../../../providers/villa_navigation_provider.dart';
import '../../expenses_history/widgets/expense_ui_helpers.dart';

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
                "Recent activity",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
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

          const Column(
            children: [
              ShimmerListCard(),
              SizedBox(height: 10),
              ShimmerListCard(),
            ],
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
    final scheme = Theme.of(context).colorScheme;
    final isPayment = activity.type == ActivityType.paymentCreated;
    final isVoided = activity.type == ActivityType.expenseVoided;
    final badgeColor = isVoided
        ? scheme.error
        : (isPayment ? Colors.orangeAccent : scheme.primary);

    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 4,
          ),
          leading: CircleAvatar(
            radius: 20,
            backgroundColor: badgeColor.withValues(alpha: 0.16),
            child: Icon(
              _activityIcon(activity),
              size: 20,
              color: badgeColor,
            ),
          ),
          title: Text(
            activity.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            activity.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (activity.amount != null)
                Text(
                  "₹${activity.amount!.toStringAsFixed(0)}",
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              const SizedBox(height: 2),
              Text(
                AppDateUtils.formatTime(activity.createdAt),
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(
            height: 1,
            indent: 72,
          ),
      ],
    );
  }


  IconData _activityIcon(
    ActivityModel activity,
  ) {
    switch (activity.type) {
      case ActivityType.expenseCreated:
        final expenseTitle = extractExpenseTitleFromActivity(
          activity.title,
          actorName: activity.actorName,
        );
        return resolveExpenseVisualFromText(
          expenseTitle,
          seed: activity.referenceId ?? activity.id,
        ).icon;

      case ActivityType.expenseVoided:
        return Icons.block_rounded;

      case ActivityType.paymentCreated:
        return Icons.north_east_rounded;
    }
  }
}