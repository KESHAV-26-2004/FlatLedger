import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_villa_model.dart';
import '../services/local_cache_service.dart';
import 'active_villa_provider.dart';
import 'activity_provider.dart';
import 'balance_provider.dart';
import 'expense_provider.dart';
import 'invitation_provider.dart';
import 'payment_repository_provider.dart';
import 'user_villas_provider.dart';
import 'villa_expenses_provider.dart';
import 'personal_ledger_provider.dart';
import 'villa_members_provider.dart';
import 'villa_join_requests_provider.dart';

final appRefreshProvider = Provider<AppRefresh>((ref) {
  return AppRefresh(ref);
});

class AppRefresh {
  final Ref ref;

  AppRefresh(this.ref);

  // ===========================================================
  // EXPENSE CREATED
  // ===========================================================

  void afterExpenseCreated({
    required String villaId,

    required String currentUserId,

    required String paidBy,

    required List<String> splitUsers,
  }) {
    // ---------------------------------------------------------
    // Villa balance
    // ---------------------------------------------------------

    ref.invalidate(villaBalanceProvider(villaId));

    // ---------------------------------------------------------
    // Villa expense history
    // ---------------------------------------------------------

    ref.read(villaExpensesProvider(villaId).notifier).refreshIfLoaded(villaId);

    // ---------------------------------------------------------
    // Activity
    // ---------------------------------------------------------

    _refreshActivity(villaId);

    // ---------------------------------------------------------
    // Personal ledgers
    // ---------------------------------------------------------

    _refreshPersonalLedgers(
      villaId: villaId,

      currentUserId: currentUserId,

      paidBy: paidBy,

      splitUsers: splitUsers,
    );
  }

  // ===========================================================
  // PAYMENT CREATED
  // ===========================================================

  void afterPaymentCreated({
    required String villaId,

    required String fromUserId,

    required String toUserId,
  }) {
    // ---------------------------------------------------------
    // Villa balance
    // ---------------------------------------------------------

    ref.invalidate(villaBalanceProvider(villaId));

    // ---------------------------------------------------------
    // Activity
    // ---------------------------------------------------------

    _refreshActivity(villaId);

    // ---------------------------------------------------------
    // Personal ledger - payer
    // ---------------------------------------------------------

    _refreshPersonalLedger(
      villaId: villaId,

      currentUserId: fromUserId,

      otherUserId: toUserId,
    );

    // ---------------------------------------------------------
    // Personal ledger - receiver
    // ---------------------------------------------------------

    _refreshPersonalLedger(
      villaId: villaId,

      currentUserId: toUserId,

      otherUserId: fromUserId,
    );

    // ---------------------------------------------------------
    // Person detail payment transaction history
    // ---------------------------------------------------------

    ref
        .read(personPaymentTransactionsProvider.notifier)
        .refreshIfMatching(
          villaId: villaId,
          userA: fromUserId,
          userB: toUserId,
        );
  }

  // ===========================================================
  // EXPENSE REVOKED
  // ===========================================================

  void afterExpenseRevoked({
    required String villaId,

    required List<String> affectedUserIds,
  }) {
    // ---------------------------------------------------------
    // Villa balance
    // ---------------------------------------------------------

    ref.invalidate(villaBalanceProvider(villaId));

    // ---------------------------------------------------------
    // Villa expense history
    // ---------------------------------------------------------

    ref.read(villaExpensesProvider(villaId).notifier).refreshIfLoaded(villaId);

    // ---------------------------------------------------------
    // Activity
    // ---------------------------------------------------------

    _refreshActivity(villaId);

    // ---------------------------------------------------------
    // Personal ledgers
    // ---------------------------------------------------------

    for (final currentUserId in affectedUserIds) {
      for (final otherUserId in affectedUserIds) {
        if (currentUserId == otherUserId) {
          continue;
        }

        _refreshPersonalLedger(
          villaId: villaId,

          currentUserId: currentUserId,

          otherUserId: otherUserId,
        );
      }
    }
  }

  // ===========================================================
  // MEMBER ACCEPTED
  // ===========================================================

  void afterMemberAccepted({required String villaId}) {
    ref.invalidate(villaMembersProvider);
    ref.invalidate(villaMembersByVillaIdProvider(villaId));
    ref.invalidate(villaJoinRequestsProvider);
    ref.invalidate(villaInvitationsProvider(villaId));
    ref.invalidate(userVillasProvider);
    _adjustActiveMemberCount(villaId, 1);
  }

  // ===========================================================
  // MEMBER ROLE AND REMOVAL
  // ===========================================================

  void afterMemberRoleChanged({required String villaId}) {
    ref.invalidate(villaMembersProvider);
    ref.invalidate(villaMembersByVillaIdProvider(villaId));
    ref.invalidate(userVillasProvider);
  }

  void afterMemberRemoved({required String villaId}) {
    afterMemberRoleChanged(villaId: villaId);
    _adjustActiveMemberCount(villaId, -1);
  }

  void _adjustActiveMemberCount(String villaId, int delta) {
    final active = ref.read(activeVillaProvider);
    if (active == null || active.villa.id != villaId || active.memberCount == null) {
      return;
    }
    final nextCount = (active.memberCount! + delta).clamp(1, 999999);
    ref.read(activeVillaProvider.notifier).selectVilla(
          UserVillaModel(
            villa: active.villa,
            role: active.role,
            memberCount: nextCount,
          ),
        );
  }

  // ===========================================================
  // ACTIVITY
  // ===========================================================

  void _refreshActivity(String villaId) {
    ref.read(homeActivityProvider.notifier).refresh(villaId);
    ref.read(activityHistoryProvider.notifier).refreshIfLoaded(villaId);
  }

  // ===========================================================
  // PERSONAL LEDGER
  // ===========================================================

  void _refreshPersonalLedger({
    required String villaId,

    required String currentUserId,

    required String otherUserId,
  }) {
    ref.invalidate(
      personalLedgerProvider(
        PersonLedgerArgs(
          villaId: villaId,

          currentUserId: currentUserId,

          otherUserId: otherUserId,

          name: '',
        ),
      ),
    );
  }

  // ===========================================================
  // MULTIPLE PERSONAL LEDGERS
  // ===========================================================

  void _refreshPersonalLedgers({
    required String villaId,

    required String currentUserId,

    required String paidBy,

    required List<String> splitUsers,
  }) {
    final affectedUsers = <String>{paidBy, ...splitUsers};

    for (final otherUserId in affectedUsers) {
      if (otherUserId == currentUserId) {
        continue;
      }

      _refreshPersonalLedger(
        villaId: villaId,

        currentUserId: currentUserId,

        otherUserId: otherUserId,
      );
    }
  }

  // ===========================================================
  // MANUAL VILLA REFRESH
  // ===========================================================

  void refreshVilla(String villaId) {
    ref.invalidate(villaBalanceProvider(villaId));

    ref.read(villaExpensesProvider(villaId).notifier).refreshIfLoaded(villaId);

    _refreshActivity(villaId);
  }

  // Dashboard and villa resume callbacks can overlap. Share one check per user.
  final _checking = <String, Future<int>>{};

  Future<int> reconcilePendingOperations(String uid) {
    return _checking.putIfAbsent(uid, () => _checkPending(uid).whenComplete(() {
      _checking.remove(uid);
    }));
  }

  Future<int> _checkPending(String uid) async {
    if (uid.isEmpty) return 0;
    final cache = LocalCacheService();
    var confirmedCount = 0;

    final pendingPayments = await cache.listPendingPayments(uid);
    for (final p in pendingPayments) {
      try {
        if (FirebaseAuth.instance.currentUser?.uid != uid) break;
        final recorded = await ref
            .read(paymentRepositoryProvider)
            .checkPaymentRecorded(villaId: p.villaId, idempotencyKey: p.key);
        if (recorded) {
          confirmedCount++;
          await cache.clearPendingPayment(uid, key: p.key);
          afterPaymentCreated(
            villaId: p.villaId,
            fromUserId: uid,
            toUserId: p.toUserId,
          );
        }
      } catch (_) {
        // Still offline or transient error; keep for next reconnect attempt.
      }
    }

    final pendingExpenses = await cache.listPendingExpenses(uid);
    for (final e in pendingExpenses) {
      try {
        if (FirebaseAuth.instance.currentUser?.uid != uid) break;
        final recorded = await ref
            .read(expenseRepositoryProvider)
            .checkExpenseRecorded(villaId: e.villaId, idempotencyKey: e.key);
        if (recorded) {
          await cache.clearPendingExpense(uid, key: e.key);
          confirmedCount++;
          refreshVilla(e.villaId);
        }
      } catch (_) {
        // Keep for next reconnect attempt.
      }
    }

    return confirmedCount;
  }
}
