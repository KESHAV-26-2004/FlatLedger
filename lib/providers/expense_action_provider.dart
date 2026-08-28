import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/activity_model.dart';
import 'activity_provider.dart';
import 'refresh_provider.dart';
import '../models/expense_model.dart';
import '../models/expense_split_model.dart';
import '../models/obligation_model.dart';
import 'expense_provider.dart';
import 'expense_split_provider.dart';
import 'obligation_provider.dart';
import 'auth_provider.dart';

final expenseActionProvider =
Provider<ExpenseActionController>((ref){

  return ExpenseActionController(
    ref,
  );

});




class ExpenseActionController {


  final Ref ref;


  ExpenseActionController(
      this.ref,
      );



  Future<void> createExpense({
    required String villaId,
    required String title,
    required String description,
    String? category,
    required double amount,
    required String paidBy,
    required List<String> splitUsers,
    required SplitType splitType,
    Map<String, double>? exactAmounts,
  }) async {
    final currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception(
        "User not logged in",
      );
    }

    if (splitUsers.isEmpty) {
      throw Exception(
        "Select at least one person",
      );
    }

    // =========================================================
    // 1. Calculate each person's share
    // =========================================================

    final Map<String, double> userAmounts = {};

    if (splitType == SplitType.equal) {
      final share =
          amount / splitUsers.length;

      for (final userId in splitUsers) {
        userAmounts[userId] = share;
      }
    }

    else if (splitType == SplitType.exact) {
      if (exactAmounts == null) {
        throw Exception(
          "Exact amounts are required",
        );
      }

      double total = 0;

      for (final userId in splitUsers) {
        final userAmount =
        exactAmounts[userId];

        if (userAmount == null || userAmount < 0) {
          throw Exception(
            "Invalid exact amount",
          );
        }

        userAmounts[userId] = userAmount;

        total += userAmount;
      }

      // Small tolerance for floating point values.
      if ((total - amount).abs() > 0.01) {
        throw Exception(
          "Exact amounts must add up to the expense amount",
        );
      }
    }

    else {
      throw Exception(
        "This split type is not supported yet",
      );
    }

    final now =
    DateTime.now();

    // =========================================================
    // 2. Create Expense
    // =========================================================

    final expense =
    ExpenseModel(
      id: '',
      villaId: villaId,
      title: title,
      description: description,
      category: category,
      amount: amount,
      paidBy: paidBy,
      createdBy: currentUser.uid,
      createdAt: now,
      updatedAt: now,
      splitType: splitType,
    );

    final expenseId =
    await ref
        .read(expenseRepositoryProvider)
        .createExpense(
      expense,
    );

    // =========================================================
    // 3. Get names for activity
    // =========================================================

    final userRepository =
    ref.read(userRepositoryProvider);

    final creator =
    await userRepository.getUserProfile(
      currentUser.uid,
    );

    final payer =
    await userRepository.getUserProfile(
      paidBy,
    );

    final creatorName =
        creator?.name ?? "User";

    final payerName =
        payer?.name ?? "User";

    // =========================================================
    // 4. Create activity
    // =========================================================

    final splitDescription =
    splitType == SplitType.equal
        ? "Split equally between ${splitUsers.length}"
        : "Split by exact amounts between ${splitUsers.length}";

    await ref
        .read(activityRepositoryProvider)
        .createActivity(
      ActivityModel(
        id: '',
        villaId: villaId,
        userId: currentUser.uid,
        type: ActivityType.expenseCreated,
        title: "$creatorName added $title expense",
        description:
        "Paid by $payerName · $splitDescription",
        amount: amount,
        referenceId: expenseId,
        actorName: creatorName,
        otherUserName: payerName,
        createdAt: now,
      ),
    );

    // =========================================================
    // 5. Create Expense Splits
    // =========================================================

    for (final userId in splitUsers) {
      final userAmount =
      userAmounts[userId]!;

      final split =
      ExpenseSplitModel(
        id: '',
        villaId: villaId,
        expenseId: expenseId,
        userId: userId,
        amount: userAmount,
        splitType: splitType,

        // Exact split does not currently need
        // percentage/shares values.
        percentage: null,
        shares: null,

        createdAt: now,
      );

      await ref
          .read(expenseSplitRepositoryProvider)
          .createExpenseSplit(
        split,
      );
    }

    // =========================================================
    // 6. Create Obligations + remember affected pairs
    //
    // Only people other than the payer owe money.
    // Their actual calculated amount is used.
    // =========================================================

    final affectedOffsetUsers = <String>[];

    for (final userId in splitUsers) {
      if (userId == paidBy) {
        continue;
      }

      final userAmount =
      userAmounts[userId]!;

      // If someone's exact share is zero,
      // there is nothing to owe and no offset is needed.
      if (userAmount <= 0) {
        continue;
      }

      final obligation =
      ObligationModel(
        id: '',
        villaId: villaId,
        expenseId: expenseId,
        fromUserId: userId,
        toUserId: paidBy,
        amount: userAmount,
      );

      await ref
          .read(obligationRepositoryProvider)
          .createObligation(
        obligation,
      );

      // An actual obligation was created for this pair,
      // so this is the only pair that needs offset checking.
      affectedOffsetUsers.add(userId);
    }

    // =========================================================
    // 6b. Apply offset ONLY to newly-created obligation pairs
    // =========================================================

    final obligationRepo =
    ref.read(obligationRepositoryProvider);

    for (final userId in affectedOffsetUsers) {
      await obligationRepo.checkAndApplyOffsetForPair(
        villaId: villaId,
        user1: userId,
        user2: paidBy,
      );
    }

    // =========================================================
    // 7. Refresh dependent data
    // =========================================================

    ref
        .read(appRefreshProvider)
        .afterExpenseCreated(
      villaId: villaId,
      currentUserId: currentUser.uid,
      paidBy: paidBy,
      splitUsers: splitUsers,
    );
  }
}