import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'activity_provider.dart';
import 'balance_provider.dart';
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

    ref.invalidate(villaExpensesProvider(villaId));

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

    ref.invalidate(villaExpensesProvider(villaId));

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

    ref.invalidate(villaJoinRequestsProvider);
  }

  // ===========================================================
  // MEMBER REMOVED
  // ===========================================================

  void afterMemberRemoved({required String villaId}) {
    ref.invalidate(villaMembersProvider);
  }

  // ===========================================================
  // ACTIVITY
  // ===========================================================

  void _refreshActivity(String villaId) {
    ref.read(homeActivityProvider.notifier).watchRealtime(villaId);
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

    ref.invalidate(villaExpensesProvider(villaId));

    _refreshActivity(villaId);
  }
}
