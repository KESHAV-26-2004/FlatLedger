import '../repositories/expense_repository.dart';
import '../repositories/obligation_repository.dart';
import '../models/activity_model.dart';
import '../repositories/activity_repository.dart';
import '../repositories/user_repository.dart';
import '../providers/refresh_provider.dart';

class ExpenseRevokeService {

  final ExpenseRepository expenseRepository;

  final ObligationRepository obligationRepository;

  final ActivityRepository activityRepository;

  final UserRepository userRepository;

  final AppRefresh appRefresh;

  ExpenseRevokeService({
    required this.expenseRepository,
    required this.obligationRepository,
    required this.activityRepository,
    required this.userRepository,
    required this.appRefresh,
  });

  Future<void> revokeExpense({
    required String expenseId,
    required String userId,
    required String villaId,
  }) async {

    final expense =
    await expenseRepository.getExpenseById(
      expenseId,
    );

    if (expense == null) {
      throw Exception("Expense not found");
    }

    final creator =
    await userRepository.getUserProfile(
      expense.createdBy,
    );

    final creatorName =
        creator?.name ?? "User";

    final obligations =
    await obligationRepository.getExpenseObligations(
      expenseId,
    );

    final affectedUserIds = <String>{};

    // =========================================================
    // 1. Cancel original obligations
    //
    // If something was already paid, create a reversal
    // obligation and a repayment activity.
    // =========================================================

    for (final obligation in obligations) {

      affectedUserIds.add(
        obligation.fromUserId,
      );

      affectedUserIds.add(
        obligation.toUserId,
      );

      final paidAmount =
          obligation.amount -
              obligation.remainingAmount;

      // Cancel original obligation
      await obligationRepository.cancelObligation(
        obligation.id,
      );

      // Nothing was paid.
      //
      // No reversal obligation.
      // No repayment activity.
      if (paidAmount <= 0) {
        continue;
      }

      // =======================================================
      // Create reversal obligation
      // =======================================================

      final reversalObligationId =
      await obligationRepository.createReversalObligation(
        original: obligation,
        amount: paidAmount,
      );

      // =======================================================
      // Get names
      // =======================================================

      final personWhoNeedsToPay =
      await userRepository.getUserProfile(
        obligation.toUserId,
      );

      final personWhoReceives =
      await userRepository.getUserProfile(
        obligation.fromUserId,
      );

      final payerName =
          personWhoNeedsToPay?.name ?? "User";

      final receiverName =
          personWhoReceives?.name ?? "User";

      // =======================================================
      // REPAYMENT ACTIVITY
      //
      // This is separate from "Expense revoked".
      //
      // Example:
      //
      // Rahul needs to pay Keshav ₹250 back
      // =======================================================

      await activityRepository.createActivity(
        ActivityModel(
          id: '',

          villaId:
          villaId,

          userId:
          userId,

          type:
          ActivityType.expenseVoided,

          title:
          "Repayment required",

          description:
          "$payerName needs to pay "
              "$receiverName ₹${paidAmount.toStringAsFixed(0)} back",

          amount:
          paidAmount,

          referenceId:
          reversalObligationId,

          actorName:
          payerName,

          otherUserName:
          receiverName,

          createdAt:
          DateTime.now(),
        ),
      );
    }

    // =========================================================
    // 2. Finally void the expense
    // =========================================================

    await expenseRepository.voidExpense(
      expenseId: expenseId,
      userId: userId,
    );

    // =========================================================
    // 3. NORMAL EXPENSE REVOKED ACTIVITY
    //
    // This is ALWAYS created.
    //
    // It does NOT say anything about repayment.
    // =========================================================

    await activityRepository.createActivity(
      ActivityModel(
        id: '',

        villaId:
        villaId,

        userId:
        userId,

        type:
        ActivityType.expenseVoided,

        title:
        "Expense revoked",

        description:
        "$creatorName revoked "
            "\"${expense.title}\" expense",

        amount:
        expense.amount,

        referenceId:
        expenseId,

        actorName:
        creatorName,

        createdAt:
        DateTime.now(),
      ),
    );

    // =========================================================
    // 4. Refresh everything affected
    // =========================================================

    appRefresh.afterExpenseRevoked(
      villaId: villaId,
      affectedUserIds: affectedUserIds.toList(),
    );
  }
}