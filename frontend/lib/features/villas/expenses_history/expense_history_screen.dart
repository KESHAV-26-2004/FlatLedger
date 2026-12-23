import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/theme_reveal_host.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../models/expense_model.dart';
import '../../../models/villa_member_model.dart';
import '../../../providers/active_villa_provider.dart';
import '../../../providers/villa_expenses_provider.dart';
import '../../../providers/villa_members_provider.dart';
import 'widgets/expense_card.dart';
import 'widgets/expense_ui_helpers.dart';

enum _ExpenseStatusFilter { all, active, revoked }

class ExpenseHistoryScreen extends ConsumerStatefulWidget {
  final String villaId;

  const ExpenseHistoryScreen({
    super.key,
    required this.villaId,
  });

  @override
  ConsumerState<ExpenseHistoryScreen> createState() =>
      _ExpenseHistoryScreenState();
}

class _ExpenseHistoryScreenState extends ConsumerState<ExpenseHistoryScreen>
    with WidgetsBindingObserver {
  static const String _allFilter = '__ALL__';

  String _selectedPaidByUserId = _allFilter;
  _ExpenseStatusFilter _statusFilter = _ExpenseStatusFilter.all;
  DateTime _clockAnchor = DateTime.now();
  Timer? _midnightTimer;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightRefresh();

    Future.microtask(() {
      if (!mounted) return;
      ref
          .read(villaExpensesProvider(widget.villaId).notifier)
          .loadInitial(widget.villaId);
    });
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {
        _clockAnchor = DateTime.now();
      });
      _scheduleMidnightRefresh();
    }
  }

  void _scheduleMidnightRefresh() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    final delay = nextMidnight.difference(now) + const Duration(seconds: 1);
    _midnightTimer = Timer(delay, () {
      if (!mounted) return;
      setState(() {
        _clockAnchor = DateTime.now();
      });
      _scheduleMidnightRefresh();
    });
  }

  String _getMemberName(
    String userId,
    List<VillaMemberModel> members,
  ) {
    for (final m in members) {
      if (m.user.id == userId) {
        return m.user.name.isNotEmpty ? m.user.name : 'Member';
      }
    }
    return '';
  }

  String _filterButtonLabel(List<VillaMemberModel> members) {
    final statusLabel = switch (_statusFilter) {
      _ExpenseStatusFilter.all => 'All',
      _ExpenseStatusFilter.active => 'Active',
      _ExpenseStatusFilter.revoked => 'Revoked',
    };
    if (_selectedPaidByUserId == _allFilter) return statusLabel;
    final memberName = _getMemberName(_selectedPaidByUserId, members);
    final nameLabel = memberName.isEmpty ? 'Member' : memberName;
    if (_statusFilter == _ExpenseStatusFilter.all) return nameLabel;
    return '$statusLabel · $nameLabel';
  }

  List<ExpenseModel> _applyLocalStatusFilter(List<ExpenseModel> items) {
    return switch (_statusFilter) {
      _ExpenseStatusFilter.all => items,
      _ExpenseStatusFilter.active =>
        items.where((e) => !e.isVoided).toList(),
      _ExpenseStatusFilter.revoked =>
        items.where((e) => e.isVoided).toList(),
    };
  }

  void _resetFilters() {
    final needsPaidByReset = _selectedPaidByUserId != _allFilter;
    setState(() {
      _statusFilter = _ExpenseStatusFilter.all;
      _selectedPaidByUserId = _allFilter;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    if (needsPaidByReset) {
      ref
          .read(villaExpensesProvider(widget.villaId).notifier)
          .setPaidByFilter(widget.villaId, null);
    }
  }

  void _handleFilterSelection(String value) {
    if (value.startsWith('status:')) {
      final statusName = value.substring('status:'.length);
      final nextStatus = _ExpenseStatusFilter.values.firstWhere(
        (s) => s.name == statusName,
        orElse: () => _ExpenseStatusFilter.all,
      );
      if (_statusFilter == nextStatus) return;
      setState(() {
        _statusFilter = nextStatus;
      });
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      return;
    }

    if (value.startsWith('paidBy:')) {
      final nextPaidBy = value.substring('paidBy:'.length);
      if (_selectedPaidByUserId == nextPaidBy) return;
      setState(() {
        _selectedPaidByUserId = nextPaidBy;
      });
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      ref
          .read(villaExpensesProvider(widget.villaId).notifier)
          .setPaidByFilter(
            widget.villaId,
            nextPaidBy == _allFilter ? null : nextPaidBy,
          );
    }
  }

  PopupMenuItem<String> _buildMenuOption({
    required String value,
    required String label,
    required bool selected,
    required Color mint,
    Widget? leading,
  }) {
    return PopupMenuItem<String>(
      value: value,
      height: 44,
      child: Row(
        children: [
          if (leading != null) ...[
            leading,
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(villaExpensesProvider(widget.villaId));
    final members =
        ref.watch(villaMembersByVillaIdProvider(widget.villaId)).value ??
            const <VillaMemberModel>[];
    final villaName = ref.watch(activeVillaProvider)?.villa.name ?? '';

    final cardColor = isDark ? const Color(0xFF1C2531) : Colors.white;
    final borderColor =
        isDark ? Colors.white.withValues(alpha: 0.11) : const Color(0xFFCBD5E0);
    final mint = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF087871);
    final muted = isDark ? const Color(0xFFA0AEC0) : const Color(0xFF576881);

    return Scaffold(
      appBar: AppBar(
        title: Text(villaName),
        actions: const [
          ThemeToggleButton(),
          SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Expenses',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.9,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Filter expenses',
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
                  onSelected: _handleFilterSelection,
                  itemBuilder: (context) => [
                    _buildMenuOption(
                      value: 'status:all',
                      label: 'All',
                      selected: _statusFilter == _ExpenseStatusFilter.all,
                      mint: mint,
                    ),
                    _buildMenuOption(
                      value: 'status:active',
                      label: 'Active',
                      selected: _statusFilter == _ExpenseStatusFilter.active,
                      mint: mint,
                    ),
                    _buildMenuOption(
                      value: 'status:revoked',
                      label: 'Revoked',
                      selected: _statusFilter == _ExpenseStatusFilter.revoked,
                      mint: mint,
                    ),
                    if (members.isNotEmpty) ...[
                      const PopupMenuDivider(height: 8),
                      PopupMenuItem<String>(
                        enabled: false,
                        height: 28,
                        child: Text(
                          'PAID BY',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: muted,
                          ),
                        ),
                      ),
                      _buildMenuOption(
                        value: 'paidBy:$_allFilter',
                        label: 'Anyone',
                        selected: _selectedPaidByUserId == _allFilter,
                        mint: mint,
                      ),
                      for (final m in members)
                        _buildMenuOption(
                          value: 'paidBy:${m.user.id}',
                          label: m.user.name.isNotEmpty ? m.user.name : 'Member',
                          selected: _selectedPaidByUserId == m.user.id,
                          mint: mint,
                          leading: UserAvatar(
                            name: m.user.name,
                            photoUrl: m.user.photoUrl,
                            radius: 13,
                          ),
                        ),
                    ],
                  ],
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
                          _filterButtonLabel(members),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _buildContent(
              context: context,
              state: state,
              members: members,
              cardColor: cardColor,
              borderColor: borderColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent({
    required BuildContext context,
    required VillaExpensesState state,
    required List<VillaMemberModel> members,
    required Color cardColor,
    required Color borderColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? const Color(0xFFA0AEC0) : const Color(0xFF576881);
    final mint = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF087871);

    // Initial loading shimmer
    if (state.loading && state.expenses.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: 5,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => const ShimmerListCard(),
      );
    }

    // Initial load error (with no loaded rows yet)
    if (state.error != null && state.expenses.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ref
            .read(villaExpensesProvider(widget.villaId).notifier)
            .refresh(
              widget.villaId,
              paidBy: _selectedPaidByUserId == _allFilter
                  ? null
                  : _selectedPaidByUserId,
            ),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            SizedBox(
              height: 280,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline_rounded, size: 42, color: muted),
                    const SizedBox(height: 12),
                    Text(
                      state.error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () => ref
                          .read(villaExpensesProvider(widget.villaId).notifier)
                          .refresh(
                            widget.villaId,
                            paidBy: _selectedPaidByUserId == _allFilter
                                ? null
                                : _selectedPaidByUserId,
                          ),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Truly empty villa
    if (state.expenses.isEmpty &&
        _selectedPaidByUserId == _allFilter &&
        _statusFilter == _ExpenseStatusFilter.all) {
      return RefreshIndicator(
        onRefresh: () => ref
            .read(villaExpensesProvider(widget.villaId).notifier)
            .refresh(widget.villaId),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: 300,
              child: Center(
                child: Text(
                  'No expenses yet',
                  style: TextStyle(color: muted, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final displayedExpenses = _applyLocalStatusFilter(state.expenses);
    final groups = groupExpensesByDate(displayedExpenses, _clockAnchor);

    // Filtered empty page (keep Show more if server hasMore!)
    if (groups.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ref
            .read(villaExpensesProvider(widget.villaId).notifier)
            .refresh(
              widget.villaId,
              paidBy: _selectedPaidByUserId == _allFilter
                  ? null
                  : _selectedPaidByUserId,
            ),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            const SizedBox(height: 70),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.receipt_long_outlined, size: 46, color: muted),
                  const SizedBox(height: 14),
                  Text(
                    state.hasMore
                        ? 'No matching expenses in the loaded list.'
                        : 'No matching expenses.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: _resetFilters,
                    icon: const Icon(Icons.clear_rounded, size: 16),
                    label: const Text('Show all expenses'),
                  ),
                ],
              ),
            ),
            if (state.hasMore) ...[
              const SizedBox(height: 20),
              _ShowMoreFooter(
                state: state,
                cardColor: cardColor,
                borderColor: borderColor,
                mint: mint,
                muted: muted,
                onLoadMore: () => ref
                    .read(villaExpensesProvider(widget.villaId).notifier)
                    .loadMore(widget.villaId),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref
          .read(villaExpensesProvider(widget.villaId).notifier)
          .refresh(
            widget.villaId,
            paidBy: _selectedPaidByUserId == _allFilter
                ? null
                : _selectedPaidByUserId,
          ),
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: groups.length + 1,
        itemBuilder: (context, index) {
          if (index == groups.length) {
            return _ShowMoreFooter(
              state: state,
              cardColor: cardColor,
              borderColor: borderColor,
              mint: mint,
              muted: muted,
              onLoadMore: () => ref
                  .read(villaExpensesProvider(widget.villaId).notifier)
                  .loadMore(widget.villaId),
            );
          }

          final group = groups[index];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  top: index == 0 ? 6 : 22,
                  bottom: 12,
                ),
                child: Text(
                  group.label,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < group.items.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: borderColor,
                        ),
                      ExpenseCard(
                        expense: group.items[i],
                        showFullDate: group.showFullDate,
                        payerNameOverride: _getMemberName(
                          group.items[i].paidBy,
                          members,
                        ),
                        onTap: () {
                          context.push(
                            '/villas/${widget.villaId}/expenses/${group.items[i].id}',
                            extra: group.items[i],
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ShowMoreFooter extends StatelessWidget {
  final VillaExpensesState state;
  final Color cardColor;
  final Color borderColor;
  final Color mint;
  final Color muted;
  final VoidCallback onLoadMore;

  const _ShowMoreFooter({
    required this.state,
    required this.cardColor,
    required this.borderColor,
    required this.mint,
    required this.muted,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    if (!state.hasMore) {
      return const SizedBox(height: 12);
    }

    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Column(
        children: [
          if (state.error != null) ...[
            Text(
              state.error!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: muted),
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            height: 48,
            child: Material(
              color: cardColor,
              shape: StadiumBorder(
                side: BorderSide(color: borderColor),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: state.loading ? null : onLoadMore,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: state.loading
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
                            state.error != null ? 'Retry' : 'Show more',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: mint,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            state.error != null
                                ? Icons.refresh_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 19,
                            color: mint,
                          ),
                        ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
