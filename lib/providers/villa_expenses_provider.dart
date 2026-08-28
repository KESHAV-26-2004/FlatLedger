import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/expense_model.dart';
import '../repositories/expense_history_repository.dart';
import 'expense_provider.dart';


// =============================================================
// REPOSITORY
// =============================================================

final expenseHistoryRepositoryProvider =
Provider<ExpenseHistoryRepository>((ref) {

  return ExpenseHistoryRepository(
    expenseRepository:
    ref.read(
      expenseRepositoryProvider,
    ),
  );

});


// =============================================================
// STATE
// =============================================================

class VillaExpensesState {

  final String? villaId;

  final List<ExpenseModel> expenses;

  final bool loading;

  final bool hasMore;

  final DocumentSnapshot? lastDocument;


  const VillaExpensesState({

    this.villaId,

    this.expenses = const [],

    this.loading = false,

    this.hasMore = true,

    this.lastDocument,

  });


  VillaExpensesState copyWith({

    String? villaId,

    List<ExpenseModel>? expenses,

    bool? loading,

    bool? hasMore,

    DocumentSnapshot? lastDocument,

  }) {

    return VillaExpensesState(

      villaId:
      villaId ?? this.villaId,

      expenses:
      expenses ?? this.expenses,

      loading:
      loading ?? this.loading,

      hasMore:
      hasMore ?? this.hasMore,

      lastDocument:
      lastDocument ?? this.lastDocument,

    );

  }

}


// =============================================================
// NOTIFIER
// =============================================================

class VillaExpensesNotifier
    extends Notifier<VillaExpensesState> {

  final String villaId;

  late ExpenseHistoryRepository repository;

  static const int pageSize = 15;

  VillaExpensesNotifier(this.villaId);

  @override
  VillaExpensesState build() {

    repository =
        ref.read(
          expenseHistoryRepositoryProvider,
        );

    return VillaExpensesState(
      villaId: villaId,
    );
  }


  // ===========================================================
  // INITIAL LOAD
  // ===========================================================

  Future<void> loadInitial(
      String villaId,
      ) async {

    if (
    state.villaId == villaId &&
        state.expenses.isNotEmpty
    ) {
      return;
    }


    if (state.loading) {
      return;
    }


    state =
        VillaExpensesState(
          villaId: villaId,
          loading: true,
        );


    try {

      final page =
      await repository.getVillaExpenses(
        villaId,
        limit: pageSize,
      );


      state =
          VillaExpensesState(

            villaId:
            villaId,

            expenses:
            page.expenses,

            lastDocument:
            page.lastDocument,

            hasMore:
            page.expenses.length == pageSize,

            loading:
            false,

          );

    }

    catch (e) {

      state =
          state.copyWith(
            loading: false,
          );

      rethrow;

    }

  }


  // ===========================================================
  // LOAD MORE
  // ===========================================================

  Future<void> loadMore(
      String villaId,
      ) async {

    if (
    state.loading ||
        !state.hasMore ||
        state.villaId != villaId
    ) {
      return;
    }


    state =
        state.copyWith(
          loading: true,
        );


    try {

      final page =
      await repository.getVillaExpenses(

        villaId,

        limit:
        pageSize,

        lastDocument:
        state.lastDocument,

      );


      final existingIds =
      state.expenses
          .map(
            (expense) => expense.id,
      )
          .toSet();


      final newExpenses =
      page.expenses.where(
            (expense) =>
        !existingIds.contains(
          expense.id,
        ),
      ).toList();


      state =
          state.copyWith(

            expenses: [

              ...state.expenses,

              ...newExpenses,

            ],

            lastDocument:
            page.lastDocument,

            hasMore:
            page.expenses.length == pageSize,

            loading:
            false,

          );

    }

    catch (e) {

      state =
          state.copyWith(
            loading: false,
          );

      rethrow;

    }

  }


  // ===========================================================
  // REFRESH
  // ===========================================================

  Future<void> refresh(
      String villaId,
      ) async {

    state =
        VillaExpensesState(
          villaId: villaId,
          loading: true,
        );


    try {

      final page =
      await repository.getVillaExpenses(

        villaId,

        limit:
        pageSize,

      );


      state =
          VillaExpensesState(

            villaId:
            villaId,

            expenses:
            page.expenses,

            lastDocument:
            page.lastDocument,

            hasMore:
            page.expenses.length == pageSize,

            loading:
            false,

          );

    }

    catch (e) {

      state =
          state.copyWith(
            loading: false,
          );

      rethrow;

    }

  }

}


// =============================================================
// PROVIDER
// =============================================================

final villaExpensesProvider =
NotifierProvider.family<
    VillaExpensesNotifier,
    VillaExpensesState,
    String>(
  VillaExpensesNotifier.new,
);