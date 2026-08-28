import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/payment_model.dart';
import '../models/person_detail_data.dart';
import '../repositories/personal_ledger_repository.dart';

import 'obligation_provider.dart';
import 'expense_provider.dart';
import 'expense_split_provider.dart';
import 'payment_repository_provider.dart';


class PersonLedgerArgs {

  final String villaId;

  final String currentUserId;

  final String otherUserId;

  final String name;


  const PersonLedgerArgs({

    required this.villaId,

    required this.currentUserId,

    required this.otherUserId,

    required this.name,

  });


  @override
  bool operator ==(Object other) {

    return other is PersonLedgerArgs &&

        other.villaId == villaId &&

        other.currentUserId == currentUserId &&

        other.otherUserId == otherUserId;

  }


  @override
  int get hashCode {

    return Object.hash(

      villaId,

      currentUserId,

      otherUserId,

    );

  }

}


// =============================================================
// REPOSITORY
// =============================================================

final personalLedgerRepositoryProvider =

Provider<PersonalLedgerRepository>((ref) {


  return PersonalLedgerRepository(

    expenseRepository:
    ref.read(
      expenseRepositoryProvider,
    ),


    // Kept for future use.
    expenseSplitRepository:
    ref.read(
      expenseSplitRepositoryProvider,
    ),


    obligationRepository:
    ref.read(
      obligationRepositoryProvider,
    ),


    paymentRepository:
    ref.read(
      paymentRepositoryProvider,
    ),

  );

});


// =============================================================
// PROVIDER
// =============================================================

final personalLedgerProvider =

FutureProvider.family<

    PersonDetailData,

    PersonLedgerArgs>(

      (ref, args) async {


    return ref

        .read(
      personalLedgerRepositoryProvider,
    )

        .getPersonLedger(

      villaId:
      args.villaId,

      currentUserId:
      args.currentUserId,

      otherUserId:
      args.otherUserId,

      name:
      args.name,

    );

  },

);


class PersonPaymentTransactionsState {

  final String? key;

  final List<PaymentModel> payments;

  final bool loading;

  final bool hasMore;

  final DocumentSnapshot? lastOutgoingDocument;

  final DocumentSnapshot? lastIncomingDocument;


  const PersonPaymentTransactionsState({

    this.key,

    this.payments = const [],

    this.loading = false,

    this.hasMore = true,

    this.lastOutgoingDocument,

    this.lastIncomingDocument,

  });


  PersonPaymentTransactionsState copyWith({

    String? key,

    List<PaymentModel>? payments,

    bool? loading,

    bool? hasMore,

    DocumentSnapshot? lastOutgoingDocument,

    DocumentSnapshot? lastIncomingDocument,

  }) {

    return PersonPaymentTransactionsState(

      key:
      key ?? this.key,

      payments:
      payments ?? this.payments,

      loading:
      loading ?? this.loading,

      hasMore:
      hasMore ?? this.hasMore,

      lastOutgoingDocument:
      lastOutgoingDocument ?? this.lastOutgoingDocument,

      lastIncomingDocument:
      lastIncomingDocument ?? this.lastIncomingDocument,

    );

  }

}


class PersonPaymentTransactionsNotifier
    extends Notifier<PersonPaymentTransactionsState> {

  late PersonalLedgerRepository _repository;


  @override
  PersonPaymentTransactionsState build() {

    _repository =
        ref.read(
          personalLedgerRepositoryProvider,
        );

    return const PersonPaymentTransactionsState();

  }


  Future<void> loadInitial(PersonLedgerArgs args) async {

    final key =
        "${args.villaId}_${args.currentUserId}_${args.otherUserId}";

    if (
    state.key == key &&
        state.payments.isNotEmpty
    ) {

      return;

    }

    await refresh(args);

  }


  Future<void> refresh(PersonLedgerArgs args) async {

    final key =
        "${args.villaId}_${args.currentUserId}_${args.otherUserId}";

    if (state.loading) {

      return;

    }

    state =
        PersonPaymentTransactionsState(
          key: key,
          loading: true,
        );

    try {

      final page =
      await _repository.getPersonTransactions(

        villaId:
        args.villaId,

        currentUserId:
        args.currentUserId,

        otherUserId:
        args.otherUserId,

        limit:
        4,

      );

      state =
          PersonPaymentTransactionsState(

            key:
            key,

            payments:
            page.payments,

            loading:
            false,

            hasMore:
            page.hasMore,

            lastOutgoingDocument:
            page.lastOutgoingDocument,

            lastIncomingDocument:
            page.lastIncomingDocument,

          );

    } catch (_) {

      state =
          state.copyWith(
            loading: false,
          );

    }

  }


  Future<void> loadMore(PersonLedgerArgs args) async {

    final key =
        "${args.villaId}_${args.currentUserId}_${args.otherUserId}";

    if (
    state.loading ||
        !state.hasMore ||
        state.key != key
    ) {

      return;

    }

    state =
        state.copyWith(
          loading: true,
        );

    try {

      final page =
      await _repository.getPersonTransactions(

        villaId:
        args.villaId,

        currentUserId:
        args.currentUserId,

        otherUserId:
        args.otherUserId,

        limit:
        15,

        lastOutgoingDocument:
        state.lastOutgoingDocument,

        lastIncomingDocument:
        state.lastIncomingDocument,

      );

      final existingIds =
      state.payments.map((payment) => payment.id).toSet();

      final newPayments =
      page.payments
          .where((payment) => !existingIds.contains(payment.id))
          .toList();

      final combined = [

        ...state.payments,

        ...newPayments,

      ]..sort(
          (a, b) => b.createdAt.compareTo(a.createdAt),
        );

      state =
          state.copyWith(

            payments:
            combined,

            loading:
            false,

            hasMore:
            page.hasMore,

            lastOutgoingDocument:
            page.lastOutgoingDocument ?? state.lastOutgoingDocument,

            lastIncomingDocument:
            page.lastIncomingDocument ?? state.lastIncomingDocument,

          );

    } catch (_) {

      state =
          state.copyWith(
            loading: false,
          );

    }

  }

}


final personPaymentTransactionsProvider =
NotifierProvider<
    PersonPaymentTransactionsNotifier,
    PersonPaymentTransactionsState
>(
  PersonPaymentTransactionsNotifier.new,
);
