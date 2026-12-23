import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/expense_model.dart';
import '../repositories/expense_history_repository.dart';
import 'expense_provider.dart';

final expenseHistoryRepositoryProvider = Provider<ExpenseHistoryRepository>((
  ref,
) {
  return ExpenseHistoryRepository(
    expenseRepository: ref.read(expenseRepositoryProvider),
  );
});

class VillaExpensesState {
  final String? villaId;
  final String? paidByFilter;
  final List<ExpenseModel> expenses;
  final bool loading;
  final bool hasMore;
  final String? lastDocument;
  final String? error;

  const VillaExpensesState({
    this.villaId,
    this.paidByFilter,
    this.expenses = const [],
    this.loading = false,
    this.hasMore = true,
    this.lastDocument,
    this.error,
  });

  VillaExpensesState copyWith({
    String? villaId,
    String? paidByFilter,
    bool clearPaidByFilter = false,
    List<ExpenseModel>? expenses,
    bool? loading,
    bool? hasMore,
    String? lastDocument,
    String? error,
    bool clearError = false,
  }) {
    return VillaExpensesState(
      villaId: villaId ?? this.villaId,
      paidByFilter: clearPaidByFilter ? null : (paidByFilter ?? this.paidByFilter),
      expenses: expenses ?? this.expenses,
      loading: loading ?? this.loading,
      hasMore: hasMore ?? this.hasMore,
      lastDocument: lastDocument ?? this.lastDocument,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class VillaExpensesNotifier extends Notifier<VillaExpensesState> {
  final String villaId;
  late ExpenseHistoryRepository repository;
  static const int pageSize = 20;

  VillaExpensesNotifier(this.villaId);

  @override
  VillaExpensesState build() {
    repository = ref.read(expenseHistoryRepositoryProvider);
    return VillaExpensesState(villaId: villaId);
  }

  Future<void> loadInitial(String villaId) async {
    if (state.villaId == villaId && state.expenses.isNotEmpty) return;
    if (state.loading) return;
    await refresh(villaId);
  }

  Future<void> setPaidByFilter(String villaId, String? paidBy) async {
    if (state.paidByFilter == paidBy && state.villaId == villaId) return;
    await _loadFirstPage(villaId, paidBy: paidBy);
  }

  Future<void> refreshIfLoaded(String villaId) async {
    if (state.villaId == villaId &&
        (state.expenses.isNotEmpty || state.paidByFilter != null)) {
      await _loadFirstPage(villaId, paidBy: state.paidByFilter);
    }
  }

  Future<void> loadMore(String villaId) async {
    if (state.loading || !state.hasMore || state.villaId != villaId) return;

    state = state.copyWith(loading: true, clearError: true);

    try {
      final page = await repository.getVillaExpenses(
        villaId,
        limit: pageSize,
        lastDocument: state.lastDocument,
        paidBy: state.paidByFilter,
      );

      final existingIds = state.expenses.map((e) => e.id).toSet();
      final newExpenses =
          page.expenses.where((e) => !existingIds.contains(e.id)).toList();

      state = state.copyWith(
        expenses: [...state.expenses, ...newExpenses],
        lastDocument: page.lastDocument,
        hasMore: page.expenses.length == pageSize,
        loading: false,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> refresh(String villaId, {String? paidBy}) async {
    await _loadFirstPage(villaId, paidBy: paidBy ?? state.paidByFilter);
  }

  Future<void> _loadFirstPage(String villaId, {required String? paidBy}) async {
    state = VillaExpensesState(
      villaId: villaId,
      paidByFilter: paidBy,
      expenses: state.villaId == villaId && state.paidByFilter == paidBy
          ? state.expenses
          : const [],
      loading: true,
    );

    try {
      final page = await repository.getVillaExpenses(
        villaId,
        limit: pageSize,
        paidBy: paidBy,
      );

      state = VillaExpensesState(
        villaId: villaId,
        paidByFilter: paidBy,
        expenses: page.expenses,
        lastDocument: page.lastDocument,
        hasMore: page.expenses.length == pageSize,
        loading: false,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }
}

final villaExpensesProvider =
    NotifierProvider.family<VillaExpensesNotifier, VillaExpensesState, String>(
      VillaExpensesNotifier.new,
    );
