import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../providers/refresh_provider.dart';
import '../../../../services/api_client.dart';
import '../../../../services/local_cache_service.dart';
import '../../expense/expense_motion.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/utils/role_permissions.dart';
import '../../../../core/widgets/glassy_wave_sheet.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../../core/widgets/theme_reveal_host.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../../models/expense_model.dart';
import '../../../../models/expense_split_model.dart';
import '../../../../models/permission.dart';
import '../../../../models/role.dart';
import '../../../../providers/active_villa_provider.dart';
import '../../../../providers/app_config_provider.dart';
import '../../../../providers/current_user_provider.dart';
import '../../../../providers/expense_provider.dart';
import '../../../../providers/expense_revoke_provider.dart';
import '../../../../providers/expense_split_provider.dart';
import '../widgets/expense_ui_helpers.dart';

class ExpenseDetailScreen extends ConsumerStatefulWidget {
  final String villaId;
  final String expenseId;
  final ExpenseModel? initialExpense;

  const ExpenseDetailScreen({
    super.key,
    required this.villaId,
    required this.expenseId,
    this.initialExpense,
  });

  @override
  ConsumerState<ExpenseDetailScreen> createState() =>
      _ExpenseDetailScreenState();
}

class _ExpenseDetailScreenState extends ConsumerState<ExpenseDetailScreen> {
  bool _revoking = false;
  final _cache = LocalCacheService();
  bool _confirmedVoid = false;
  bool _hasPending = false;
  Future<ExpenseModel?>? _expenseFuture;

  @override
  void initState() {
    super.initState();
    unawaited(_restoreRevocation());
    if (widget.initialExpense == null) {
      _expenseFuture = ref
          .read(expenseRepositoryProvider)
          .getExpenseById(villaId: widget.villaId, expenseId: widget.expenseId);
    }
  }

  String _splitModeLabel(List<ExpenseSplitModel> list) {
    if (list.isEmpty) return '';
    switch (list.first.splitType) {
      case SplitType.shares:
        return 'By shares';
      case SplitType.exact:
        return 'Exact amounts';
      case SplitType.percentage:
        return 'By percentage';
      case SplitType.oneToOne:
        return '1-to-1 split';
      case SplitType.equal:
        return 'Equal split';
    }
  }

  String _splitSubtitle(ExpenseSplitModel split, double totalAmount) {
    switch (split.splitType) {
      case SplitType.shares:
        final s = split.shares ?? 1;
        final label = s % 1 == 0 ? s.toInt().toString() : s.toString();
        return '$label ${s == 1 ? 'share' : 'shares'}';
      case SplitType.equal:
      case SplitType.percentage:
      case SplitType.oneToOne:
        if (totalAmount <= 0) return 'Equal';
        final pct = (split.amount / totalAmount) * 100;
        final formatted =
            pct % 1 == 0 ? pct.toStringAsFixed(0) : pct.toStringAsFixed(1);
        return '$formatted%';
      case SplitType.exact:
        return 'Exact amount';
    }
  }

  Color _segmentColor(int index, bool isDark, bool isRevoked) {
    if (index == 0) {
      return isRevoked
          ? (isDark ? const Color(0xFF4FD1C5) : const Color(0xFF087871))
          : (isDark ? const Color(0xFF4FD1C5) : const Color(0xFF087871));
    }
    final palette =
        isDark
            ? const [
              Color(0xFF4FD1C5),
              Color(0xFFAC96F5),
              Color(0xFF85C8FF),
              Color(0xFFFFC570),
              Color(0xFFFC9295),
            ]
            : const [
              Color(0xFF087871),
              Color(0xFF7352BD),
              Color(0xFF196BB4),
              Color(0xFFAC5900),
              Color(0xFFB93645),
            ];
    return palette[index % palette.length];
  }

  bool _sameAccount(String uid) =>
      mounted && FirebaseAuth.instance.currentUser?.uid == uid;

  Future<bool> _checkRevoked(String uid) async {
    if (!_sameAccount(uid)) {
      throw const ApiException(statusCode: 401, message: 'Account changed.');
    }
    final latest = await ref
        .read(expenseRepositoryProvider)
        .getExpenseById(villaId: widget.villaId, expenseId: widget.expenseId);
    if (latest == null || !_sameAccount(uid)) {
      throw StateError('Status unavailable');
    }
    return latest.isVoided;
  }

  void _markRevoked(String uid, String key, bool recovered) {
    if (!_sameAccount(uid)) return;
    setState(() {
      _confirmedVoid = true;
      _hasPending = false;
    });
    unawaited(
      _cache.clearRevocation(uid, widget.villaId, widget.expenseId, key),
    );
    if (recovered) ref.read(appRefreshProvider).refreshVilla(widget.villaId);
  }

  Future<void> _restoreRevocation() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final pending = await _cache.pendingRevocation(
        uid,
        widget.villaId,
        widget.expenseId,
      );
      if (pending == null ||
          !_sameAccount(uid) ||
          _revoking ||
          _confirmedVoid) {
        return;
      }
      setState(() => _hasPending = true);
      if (await _checkRevoked(uid) && !_revoking && !_confirmedVoid) {
        _markRevoked(uid, pending.key, true);
      }
    } catch (_) {
      // Keep the reference so the user can check again after reconnecting.
    }
  }

  Future<void> _openRevokeSheet({
    required BuildContext context,
    required ExpenseModel expense,
    required String currentUserId,
  }) async {
    if (_revoking || _confirmedVoid || !_sameAccount(currentUserId)) return;
    setState(() => _revoking = true);
    final uid = currentUserId;
    final villaId = expense.villaId;
    try {
      final pending = await _cache.pendingRevocation(uid, villaId, expense.id);
      if (!context.mounted || !_sameAccount(uid)) return;
      final key = pending?.key ?? const Uuid().v4();
      final started =
          pending == null
              ? DateTime.now()
              : DateTime.fromMillisecondsSinceEpoch(pending.createdAtMs);
      final list =
          ref.read(expenseSplitsProvider(expense.id)).asData?.value ??
          <ExpenseSplitModel>[];
      final equal =
          list.length > 1 &&
          list.every((s) => s.amount == list.first.amount) &&
          (list.first.amount * 100).round() * list.length ==
              (expense.amount * 100).round();
      void ensureActive() {
        if (!_sameAccount(uid) ||
            ref.read(activeVillaProvider)?.villa.id != villaId) {
          throw const ApiException(
            statusCode: 401,
            message: 'Please reopen this villa.',
          );
        }
      }

      var persisted = pending != null;
      await showGlassyWaveSheet<void>(
        context: context,
        isDismissible: false,
        builder:
            (sheetCtx) => ExpenseMotion(
              revoke: true,
              resume: pending != null,
              title: expense.title,
              amount: expense.amount,
              started: started,
              count: list.length,
              each: equal ? list.first.amount : null,
              check: () => _checkRevoked(uid),
              submit: () async {
                ensureActive();
                if (!persisted) {
                  await _cache.saveRevocation(
                    uid,
                    villaId,
                    expense.id,
                    key,
                    started.millisecondsSinceEpoch,
                  );
                  persisted = true;
                  ensureActive();
                  setState(() => _hasPending = true);
                }
                await ref
                    .read(expenseRevokeProvider)
                    .revokeExpense(
                      expenseId: expense.id,
                      userId: uid,
                      villaId: villaId,
                      idempotencyKey: key,
                    );
              },
              onConfirmed: (recovered) => _markRevoked(uid, key, recovered),
              onExpiredReview: () {
                if (!_sameAccount(uid)) return;
                unawaited(
                  _cache.clearRevocation(uid, villaId, expense.id, key),
                );
                setState(() => _hasPending = false);
              },
              onClose: () => Navigator.pop(sheetCtx),
            ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open revocation. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _revoking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final initial = widget.initialExpense;
    if (initial != null) {
      return _buildWithExpense(context, initial);
    }

    return FutureBuilder<ExpenseModel?>(
      future: _expenseFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: SafeArea(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    ShimmerListCard(height: 160),
                    SizedBox(height: 16),
                    ShimmerListCard(),
                    SizedBox(height: 10),
                    ShimmerListCard(),
                  ],
                ),
              ),
            ),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Expense details')),
            body: Center(child: Text(snapshot.error.toString())),
          );
        }
        final loaded = snapshot.data;
        if (loaded == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Expense details')),
            body: const Center(child: Text('Expense not found')),
          );
        }
        return _buildWithExpense(context, loaded);
      },
    );
  }

  Widget _buildWithExpense(BuildContext context, ExpenseModel expense) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUser = ref.watch(currentUserProvider);
    final isRevoked = expense.isVoided || _confirmedVoid;
    final splits = ref.watch(expenseSplitsProvider(expense.id));
    final isReadOnly =
        ref.watch(appConfigProvider).asData?.value?.readOnlyMode == true;

    return currentUser.when(
      loading: () => const Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                ShimmerListCard(height: 160),
                SizedBox(height: 16),
                ShimmerListCard(),
              ],
            ),
          ),
        ),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text(e.toString())),
      ),
      data: (user) {
        if (user == null) {
          return const Scaffold(
            body: Center(child: Text('User not found')),
          );
        }

        final currentUserId = user.id;
        final villaName = ref.watch(activeVillaProvider)?.villa.name ?? '';
        final visual = resolveExpenseVisual(expense);
        final cardColor = isDark ? const Color(0xFF1C2531) : Colors.white;
        final borderColor = isDark
            ? Colors.white.withValues(alpha: 0.11)
            : const Color(0xFFCBD5E0);
        final muted =
            isDark ? const Color(0xFFA0AEC0) : const Color(0xFF576881);
        final mint =
            isDark ? const Color(0xFF4FD1C5) : const Color(0xFF087871);
        final red =
            isDark ? const Color(0xFFFC9295) : const Color(0xFFB93645);
        final heroTint = isRevoked
            ? const Color(0xFFFC8181)
            : const Color(0xFF4FD1C5);
        final bgColor = Theme.of(context).scaffoldBackgroundColor;

        return Scaffold(
          appBar: AppBar(
            title: Text(villaName),
            actions: const [
              ThemeToggleButton(),
              SizedBox(width: 4),
            ],
          ),
          body: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              6,
              20,
              32 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Expense details',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.9,
                  ),
                ),
                const SizedBox(height: 18),

                // Hero card with silk wave backdrop
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(25),
                    color: bgColor,
                    border: Border.all(
                      color: Color.lerp(borderColor, heroTint, 0.36)!,
                    ),
                    gradient: RadialGradient(
                      center: const Alignment(0, 1.05),
                      radius: 1.15,
                      colors: [
                        heroTint.withValues(alpha: isDark ? 0.16 : 0.13),
                        bgColor,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0A4544)
                            .withValues(alpha: isDark ? 0.14 : 0.07),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: -14,
                        height: 112,
                        child: IgnorePointer(
                          child: Opacity(
                            opacity: isDark ? 0.36 : 0.28,
                            child: ColorFiltered(
                              colorFilter: ColorFilter.mode(
                                heroTint,
                                BlendMode.srcATop,
                              ),
                              child: Image.asset(
                                'assets/sheets/silk.webp',
                                fit: BoxFit.cover,
                                alignment: Alignment.bottomCenter,
                                errorBuilder: (_, __, ___) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 26),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ExpenseIconBadge(
                                  style: visual,
                                  size: 36,
                                  iconSize: 19,
                                ),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Text(
                                    expense.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              formatExpenseAmount(expense.amount),
                              style: const TextStyle(
                                fontSize: 42,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -1.3,
                                height: 1.2,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Consumer(
                              builder: (context, ref, _) {
                                final payer = ref.watch(
                                  userByIdProvider(expense.paidBy),
                                );
                                final payerName = payer.when(
                                  loading: () => '...',
                                  error: (_, __) => 'Member',
                                  data: (p) => (p?.name.isNotEmpty ?? false)
                                      ? p!.name
                                      : 'Member',
                                );
                                return Text.rich(
                                  TextSpan(
                                    style: const TextStyle(fontSize: 14),
                                    children: [
                                      TextSpan(
                                        text: 'Paid by ',
                                        style: TextStyle(color: muted),
                                      ),
                                      TextSpan(
                                        text: payerName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  textAlign: TextAlign.center,
                                );
                              },
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formatExactExpenseDateTime(expense.createdAt),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Revoked notice banner
                if (isRevoked) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: red.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: red.withValues(alpha: 0.39),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.block_rounded, size: 22, color: red),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Expense revoked',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: red,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Excluded from current balances.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Split details section
                const SizedBox(height: 26),
                splits.when(
                  loading: () => const Column(
                    children: [
                      ShimmerListCard(),
                      SizedBox(height: 10),
                      ShimmerListCard(),
                    ],
                  ),
                  error: (e, _) => Text(e.toString()),
                  data: (list) {
                    if (list.isEmpty) {
                      return Text(
                        'Split details are unavailable.',
                        style: TextStyle(color: muted),
                      );
                    }
                    final totalFlexBase = list.fold<double>(
                      0,
                      (sum, item) => sum + math.max(0, item.amount),
                    );

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isRevoked
                                  ? 'Original split'
                                  : 'Split details',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                              ),
                            ),
                            Text(
                              _splitModeLabel(list),
                              style: TextStyle(
                                fontSize: 14,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 13),
                        Container(
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: borderColor),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              // Proportional split bar
                              if (totalFlexBase > 0)
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(17, 19, 17, 5),
                                  child: Row(
                                    children: [
                                      for (var i = 0; i < list.length; i++) ...[
                                        if (i > 0) const SizedBox(width: 4),
                                        Expanded(
                                          flex: math.max(
                                            1,
                                            (list[i].amount * 100).round(),
                                          ),
                                          child: Container(
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: _segmentColor(
                                                i,
                                                isDark,
                                                isRevoked,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              for (var i = 0; i < list.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: borderColor,
                                  ),
                                _SplitPersonRow(
                                  split: list[i],
                                  dotColor: _segmentColor(
                                    i,
                                    isDark,
                                    isRevoked,
                                  ),
                                  isCurrentUser:
                                      list[i].userId == currentUserId,
                                  subtitle:
                                      _splitSubtitle(list[i], expense.amount),
                                  mint: mint,
                                  muted: muted,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),

                // Revoke button (blocked for viewers; creator/payer/owner/admin & active only)
                Builder(
                  builder: (context) {
                    final activeRole = ref.watch(activeVillaProvider)?.role;
                    final canRevoke =
                        !isRevoked &&
                        activeRole != null &&
                        activeRole != VillaRole.viewer &&
                        (RolePermissions.hasPermission(
                              activeRole,
                              Permission.voidExpense,
                            ) ||
                            currentUserId == expense.createdBy ||
                            currentUserId == expense.paidBy);
                    if (!canRevoke) return const SizedBox.shrink();
                    return Column(
                      children: [
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          height: 53,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: red,
                              backgroundColor: red.withValues(alpha: 0.06),
                              side: BorderSide(
                                color: red.withValues(alpha: 0.39),
                              ),
                              shape: const StadiumBorder(),
                              textStyle: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onPressed: (_revoking || isReadOnly)
                                ? null
                                : () => _openRevokeSheet(
                                      context: context,
                                      expense: expense,
                                      currentUserId: currentUserId,
                                    ),
                            icon: const Icon(Icons.undo_rounded, size: 20),
                            label: Text(
                              isReadOnly
                                  ? 'Revoke unavailable in maintenance'
                                  : _hasPending
                                      ? 'Review revocation'
                                      : 'Revoke expense',
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SplitPersonRow extends ConsumerWidget {
  final ExpenseSplitModel split;
  final Color dotColor;
  final bool isCurrentUser;
  final String subtitle;
  final Color mint;
  final Color muted;

  const _SplitPersonRow({
    required this.split,
    required this.dotColor,
    required this.isCurrentUser,
    required this.subtitle,
    required this.mint,
    required this.muted,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userByIdProvider(split.userId));
    final displayName = profile.when(
      loading: () => 'Loading...',
      error: (_, __) => 'Member',
      data: (u) => (u?.name.isNotEmpty ?? false) ? u!.name : 'Member',
    );
    final photoUrl = profile.asData?.value?.photoUrl;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 11),
          UserAvatar(
            name: displayName,
            photoUrl: photoUrl,
            radius: 20.5,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.35,
                        ),
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: mint.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'YOU',
                          style: TextStyle(
                            color: mint,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            formatExpenseAmount(split.amount),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
