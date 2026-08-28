import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/person_detail_data.dart';
import '../models/person_obligation_model.dart';
import '../models/obligation_model.dart';
import '../models/person_balance_summary_model.dart';
import 'expense_split_repository.dart';
import 'expense_repository.dart';
import 'obligation_repository.dart';
import 'payment_repository.dart';


class PersonalLedgerRepository {


  final ExpenseRepository expenseRepository;


  // Kept for future use.
  //
  // Nothing inside getPersonLedger() currently calls it.
  final ExpenseSplitRepository expenseSplitRepository;


  final ObligationRepository obligationRepository;


  final PaymentRepository paymentRepository;


  PersonalLedgerRepository({

    required this.expenseRepository,

    required this.expenseSplitRepository,

    required this.obligationRepository,

    required this.paymentRepository,

  });


  // ===========================================================
  // PERSON BALANCE
  //
  // This only fetches obligations.
  //
  // No:
  // - expenses
  // - expense splits
  // - payment transactions
  //
  // ===========================================================

  Future<PersonDetailData> getPersonLedger({

    required String villaId,

    required String currentUserId,

    required String otherUserId,

    required String name,

  }) async {


    // =========================================================
    // OBLIGATIONS
    // =========================================================

    final obligations =
    await obligationRepository.getBetweenUsers(

      villaId:
      villaId,

      user1:
      currentUserId,

      user2:
      otherUserId,

    );


    // =========================================================
    // ACTIVE OBLIGATIONS
    //
    // Used by payment screen.
    //
    // Ignore:
    // - settled
    // - voided
    // - offset
    // - cancelled
    // - zero remaining
    // =========================================================

    final activeObligations =

    obligations

        .where(
          (obligation) =>

      obligation.remainingAmount > 0 &&

          obligation.status !=
              ObligationStatus.settled &&

          obligation.status !=
              ObligationStatus.voided &&

          obligation.status !=
              ObligationStatus.offset &&

          obligation.status !=
              ObligationStatus.cancelled,

    )

        .map(
          (obligation) =>

          PersonObligationModel(

            id:
            obligation.id,

            fromUserId:
            obligation.fromUserId,

            toUserId:
            obligation.toUserId,

            amount:
            obligation.amount,

            remainingAmount:
            obligation.remainingAmount,

          ),

    )

        .toList();


    // =========================================================
    // BALANCE
    // =========================================================

    double theyOwe = 0;

    double youOwe = 0;


    for (final obligation in obligations) {


      if (

      obligation.remainingAmount <= 0 ||

          obligation.status ==
              ObligationStatus.settled ||

          obligation.status ==
              ObligationStatus.voided ||

          obligation.status ==
              ObligationStatus.offset ||

          obligation.status ==
              ObligationStatus.cancelled

      ) {

        continue;

      }


      // -------------------------------------------------------
      // YOU OWE THEM
      // -------------------------------------------------------

      if (
      obligation.fromUserId ==
          currentUserId
      ) {

        youOwe +=
            obligation.remainingAmount;

      }


      // -------------------------------------------------------
      // THEY OWE YOU
      // -------------------------------------------------------

      if (
      obligation.toUserId ==
          currentUserId
      ) {

        theyOwe +=
            obligation.remainingAmount;

      }

    }


    // =========================================================
    // RESULT
    //
    // PersonDetailData still requires summary because the
    // existing model has not been removed.
    //
    // We are NOT calculating the old summary values anymore.
    // =========================================================

    return PersonDetailData(

      userId:
      otherUserId,

      name:
      name,

      summary:
      PersonBalanceSummaryModel(

        youPaid:
        0,

        theyPaid:
        0,

        yourShare:
        0,

        theirShare:
        0,

        youOwe:
        youOwe,

        theyOwe:
        theyOwe,

        netBalance:
        theyOwe - youOwe,

      ),

      obligations:
      activeObligations,

      transactions:
      const [],

    );

  }


  // ===========================================================
  // PERSON TRANSACTIONS
  //
  // PAYMENT ONLY
  //
  // First call:
  //     4 records
  //
  // Load more:
  //     15 records
  //
  // ===========================================================

  Future<PaymentPage> getPersonTransactions({

    required String villaId,

    required String currentUserId,

    required String otherUserId,

    int limit = 4,

    DocumentSnapshot? lastOutgoingDocument,

    DocumentSnapshot? lastIncomingDocument,

  }) {

    return paymentRepository
        .getPaymentsBetweenUsersPaginated(

      villaId:
      villaId,

      user1:
      currentUserId,

      user2:
      otherUserId,

      limit:
      limit,

      lastOutgoingDocument:
      lastOutgoingDocument,

      lastIncomingDocument:
      lastIncomingDocument,

    );

  }

}
