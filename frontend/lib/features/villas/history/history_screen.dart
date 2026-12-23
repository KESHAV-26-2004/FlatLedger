import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../models/activity_model.dart';
import '../../../providers/activity_provider.dart';
import '../expenses_history/widgets/expense_ui_helpers.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  final String villaId;

  const HistoryScreen({
    super.key,
    required this.villaId,
  });

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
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
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.villaId != widget.villaId && widget.villaId.isNotEmpty) {
      Future.microtask(() {
        ref
            .read(activityHistoryProvider.notifier)
            .loadInitial(widget.villaId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(
      activityHistoryProvider,
    );

    final filteredActivities = state.activities.where((activity) {
      switch (_filter) {
        case ActivityFilter.all:
          return true;

        case ActivityFilter.expenses:
          return activity.type == ActivityType.expenseCreated ||
              activity.type == ActivityType.expenseVoided;

        case ActivityFilter.payments:
          return activity.type == ActivityType.paymentCreated;
      }
    }).toList();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1C2531) : Colors.white;
    final borderColor =
        isDark ? Colors.white.withValues(alpha: 0.11) : const Color(0xFFCBD5E0);
    final mint = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF087871);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  "History",
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.9,
                  ),
                ),
              ),
              PopupMenuButton<ActivityFilter>(
                position: PopupMenuPosition.under,
                offset: const Offset(0, 6),
                color: cardColor,
                surfaceTintColor: Colors.transparent,
                elevation: 10,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: borderColor),
                ),
                onSelected: (value) {
                  setState(() {
                    _filter = value;
                  });
                },
                tooltip: "Filter history",
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.filter_list_rounded, size: 16),
                      const SizedBox(width: 7),
                      Text(
                        _filter.label,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                    ],
                  ),
                ),
                itemBuilder: (context) {
                  return ActivityFilter.values.map((filter) {
                    final selected = _filter == filter;
                    return PopupMenuItem<ActivityFilter>(
                      value: filter,
                      height: 44,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              filter.label,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected ? mint : null,
                              ),
                            ),
                          ),
                          if (selected) ...[
                            const SizedBox(width: 10),
                            Icon(Icons.check_rounded, size: 18, color: mint),
                          ],
                        ],
                      ),
                    );
                  }).toList();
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
    final bottomClearance = 20 + MediaQuery.paddingOf(context).bottom;

    if (state.loading && activities.isEmpty) {
      return ListView.separated(
        padding: EdgeInsets.fromLTRB(16, 8, 16, bottomClearance),
        itemCount: 5,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => const ShimmerListCard(),
      );
    }

    if (activities.isEmpty) {
      return RefreshIndicator(
        onRefresh: () {
          return ref
              .read(activityHistoryProvider.notifier)
              .refresh(widget.villaId);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            Padding(
              padding: EdgeInsets.all(30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 80),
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
          ],
        ),
      );
    }

    final groups = _groupActivitiesByPeriod(activities);

    return RefreshIndicator(
      onRefresh: () {
        return ref
            .read(activityHistoryProvider.notifier)
            .refresh(widget.villaId);
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, bottomClearance),
        itemCount: groups.length + (state.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == groups.length) {
            return _HistoryShowMoreFooter(
              loading: state.loading,
              onLoadMore: () {
                ref
                    .read(activityHistoryProvider.notifier)
                    .loadMore(widget.villaId);
              },
            );
          }

          final group = groups[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    group.label,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Card(
                  clipBehavior: Clip.antiAlias,
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < group.items.length; i++) ...[
                        _ActivityHistoryRow(
                          activity: group.items[i],
                          showShortDate: group.label != "Today" &&
                              group.label != "Yesterday",
                        ),
                        if (i < group.items.length - 1)
                          const Divider(height: 1, indent: 70),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<_ActivityGroup> _groupActivitiesByPeriod(
    List<ActivityModel> activities,
  ) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));
    final weekStart = todayStart.subtract(const Duration(days: 6));

    final Map<String, List<ActivityModel>> buckets = {};
    final List<String> order = [];

    for (final activity in activities) {
      final local = activity.createdAt.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      final String label;
      if (!day.isBefore(todayStart)) {
        label = "Today";
      } else if (!day.isBefore(yesterdayStart)) {
        label = "Yesterday";
      } else if (!day.isBefore(weekStart)) {
        label = "This Week";
      } else if (local.year == now.year && local.month == now.month) {
        label = "This Month";
      } else if (local.year == now.year) {
        label = "This Year";
      } else {
        label = "${local.year}";
      }

      if (!buckets.containsKey(label)) {
        buckets[label] = [];
        order.add(label);
      }
      buckets[label]!.add(activity);
    }

    return [
      for (final label in order)
        _ActivityGroup(label: label, items: buckets[label]!),
    ];
  }
}

class _ActivityGroup {
  final String label;
  final List<ActivityModel> items;

  const _ActivityGroup({
    required this.label,
    required this.items,
  });
}

// =============================================================
// FILTER
// =============================================================

enum ActivityFilter {
  all,
  expenses,
  payments,
}

extension ActivityFilterExtension on ActivityFilter {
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
// ACTIVITY ROW
// =============================================================

class _ActivityHistoryRow extends StatelessWidget {
  final ActivityModel activity;
  final bool showShortDate;

  const _ActivityHistoryRow({
    required this.activity,
    required this.showShortDate,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isPayment = activity.type == ActivityType.paymentCreated;
    final isVoided = activity.type == ActivityType.expenseVoided;
    final badgeColor = isVoided
        ? scheme.error
        : (isPayment ? Colors.orangeAccent : scheme.primary);

    final timeLabel = showShortDate
        ? AppDateUtils.formatRelativeDateTime(activity.createdAt)
        : AppDateUtils.formatTime(activity.createdAt);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          CircleAvatar(
            radius: 21,
            backgroundColor: badgeColor.withValues(alpha: 0.16),
            child: Icon(
              _activityIcon(activity),
              size: 20,
              color: badgeColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  activity.description,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (activity.amount != null)
                Text(
                  activity.amount! % 1 == 0
                      ? "₹${activity.amount!.toStringAsFixed(0)}"
                      : "₹${activity.amount!.toStringAsFixed(2)}",
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              const SizedBox(height: 2),
              Text(
                timeLabel,
                style: TextStyle(
                  fontSize: 11.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _activityIcon(ActivityModel activity) {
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

class _HistoryShowMoreFooter extends StatelessWidget {
  final bool loading;
  final VoidCallback onLoadMore;

  const _HistoryShowMoreFooter({
    required this.loading,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1C2531) : Colors.white;
    final borderColor =
        isDark ? Colors.white.withValues(alpha: 0.11) : const Color(0xFFCBD5E0);
    final mint = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF087871);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: Material(
          color: cardColor,
          shape: StadiumBorder(
            side: BorderSide(color: borderColor),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: loading ? null : onLoadMore,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: loading
                  ? [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: mint,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Loading…',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: muted,
                        ),
                      ),
                    ]
                  : [
                      Text(
                        'Show more',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: mint,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 19,
                        color: mint,
                      ),
                    ],
            ),
          ),
        ),
      ),
    );
  }
}
