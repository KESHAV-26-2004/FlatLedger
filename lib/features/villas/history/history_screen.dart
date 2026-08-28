import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/activity_model.dart';
import '../../../providers/activity_provider.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  final String villaId;

  const HistoryScreen({
    super.key,
    required this.villaId,
  });

  @override
  ConsumerState<HistoryScreen> createState() =>
      _HistoryScreenState();
}

class _HistoryScreenState
    extends ConsumerState<HistoryScreen> {

  ActivityFilter _filter = ActivityFilter.all;

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      ref
          .read(activityHistoryProvider.notifier)
          .loadInitial(widget.villaId);
    });
  }

  @override
  Widget build(BuildContext context) {

    final state = ref.watch(
      activityHistoryProvider,
    );

    final filteredActivities =
    state.activities.where((activity) {

      switch (_filter) {

        case ActivityFilter.all:
          return true;

        case ActivityFilter.expenses:
          return activity.type ==
              ActivityType.expenseCreated ||
              activity.type ==
                  ActivityType.expenseVoided;

        case ActivityFilter.payments:
          return activity.type ==
              ActivityType.paymentCreated;
      }

    }).toList();

    return Column(
      children: [

        // =====================================================
        // SMALL HEADER
        // =====================================================

        Padding(
          padding: const EdgeInsets.fromLTRB(
            20,
            16,
            16,
            8,
          ),

          child: Row(
            children: [

              const Expanded(
                child: Text(
                  "ACTIVITY",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                  ),
                ),
              ),

              // Small filter
              PopupMenuButton<ActivityFilter>(
                initialValue: _filter,

                onSelected: (value) {
                  setState(() {
                    _filter = value;
                  });
                },

                tooltip: "Filter",

                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [

                    Text(
                      _filter.label,
                      style: const TextStyle(
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(width: 3),

                    const Icon(
                      Icons.keyboard_arrow_down,
                      size: 18,
                    ),
                  ],
                ),

                itemBuilder: (context) {
                  return ActivityFilter.values
                      .map(
                        (filter) =>
                        PopupMenuItem<ActivityFilter>(
                          value: filter,
                          child: Text(
                            filter.label,
                          ),
                        ),
                  )
                      .toList();
                },
              ),
            ],
          ),
        ),

        // =====================================================
        // CONTENT
        // =====================================================

        Expanded(
          child: _buildContent(
            state,
            filteredActivities,
          ),
        ),
      ],
    );
  }

  Widget _buildContent(
      ActivityHistoryState state,
      List<ActivityModel> activities,
      ) {
    if (state.loading && activities.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (activities.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.history_outlined,
                size: 42,
              ),

              SizedBox(height: 12),

              Text(
                "No activity yet",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),

              SizedBox(height: 4),

              Text(
                "Expenses and payments will appear here",
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () {
        return ref
            .read(activityHistoryProvider.notifier)
            .refresh(widget.villaId);
      },

      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(
          16,
          4,
          16,
          24,
        ),

        itemCount:
        activities.length +
            (state.hasMore ? 1 : 0),

        itemBuilder: (context, index) {

          // =====================================================
          // LOAD MORE BUTTON
          // =====================================================

          if (index == activities.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 16,
              ),

              child: Center(
                child: state.loading
                    ? const CircularProgressIndicator()
                    : OutlinedButton(
                  onPressed: () {
                    ref
                        .read(
                      activityHistoryProvider
                          .notifier,
                    )
                        .loadMore(
                      widget.villaId,
                    );
                  },

                  child: const Text(
                    "Load More",
                  ),
                ),
              ),
            );
          }

          // =====================================================
          // ACTIVITY
          // =====================================================

          final activity =
          activities[index];

          return _ActivityHistoryCard(
            activity: activity,
          );
        },
      ),
    );
  }
}


// =============================================================
// FILTER
// =============================================================

enum ActivityFilter {

  all,

  expenses,

  payments,

}

extension ActivityFilterExtension
on ActivityFilter {

  String get label {

    switch (this) {

      case ActivityFilter.all:
        return "All";

      case ActivityFilter.expenses:
        return "Expenses";

      case ActivityFilter.payments:
        return "Payments";
    }
  }
}


// =============================================================
// ACTIVITY CARD
// =============================================================

class _ActivityHistoryCard
    extends StatelessWidget {

  final ActivityModel activity;

  const _ActivityHistoryCard({
    required this.activity,
  });

  @override
  Widget build(BuildContext context) {

    return Card(
      margin: const EdgeInsets.only(
        bottom: 10,
      ),

      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),

        child: Row(
          crossAxisAlignment:
          CrossAxisAlignment.start,

          children: [

            // =================================================
            // ICON
            // =================================================

            CircleAvatar(
              radius: 21,

              child: Icon(
                _activityIcon(
                  activity.type,
                ),

                size: 21,
              ),
            ),

            const SizedBox(width: 12),

            // =================================================
            // DETAILS
            // =================================================

            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,

                children: [

                  Row(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,

                    children: [

                      Expanded(
                        child: Text(
                          activity.title,
                          style: const TextStyle(
                            fontWeight:
                            FontWeight.w600,
                            fontSize: 14,
                          ),

                          maxLines: 2,

                          overflow:
                          TextOverflow.ellipsis,
                        ),
                      ),

                      if (activity.amount != null)
                        const SizedBox(width: 8),

                      if (activity.amount != null)
                        Text(
                          "₹${activity.amount!.toStringAsFixed(0)}",
                          style: const TextStyle(
                            fontWeight:
                            FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 1),

                  Text(
                    activity.description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.color
                          ?.withOpacity(0.7),
                    ),

                    maxLines: 2,

                    overflow:
                    TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 1),

                  Text(
                    _formatTime(
                      activity.createdAt,
                    ),

                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.color
                          ?.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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

  String _formatTime(DateTime dateTime) {

    final hour =
    dateTime.hour % 12 == 0
        ? 12
        : dateTime.hour % 12;

    final minute =
    dateTime.minute
        .toString()
        .padLeft(2, '0');

    final period =
    dateTime.hour >= 12
        ? "PM"
        : "AM";

    return "$hour:$minute $period";
  }
}