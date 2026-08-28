import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/villa_expenses_provider.dart';
import 'widgets/expense_card.dart';
import 'package:go_router/go_router.dart';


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


class _ExpenseHistoryScreenState
    extends ConsumerState<ExpenseHistoryScreen> {


  @override
  void initState() {

    super.initState();

    Future.microtask(() {

      ref
          .read(
        villaExpensesProvider(
          widget.villaId,
        ).notifier,
      )
          .loadInitial(widget.villaId);

    });

  }


  @override
  Widget build(BuildContext context) {

    final state =
    ref.watch(
      villaExpensesProvider(
        widget.villaId,
      ),
    );


    return Scaffold(

      appBar: AppBar(

        title: const Text(
          "Expenses",
        ),

      ),


      body: _buildContent(state),

    );

  }


  Widget _buildContent(
      VillaExpensesState state,
      ) {


    // =========================================================
    // INITIAL LOADING
    // =========================================================

    if (
    state.loading &&
        state.expenses.isEmpty
    ) {

      return const Center(
        child: CircularProgressIndicator(),
      );

    }


    // =========================================================
    // ERROR
    // =========================================================

    if (state.expenses.isEmpty) {

      return RefreshIndicator(

        onRefresh: () {

          return ref
              .read(
            villaExpensesProvider(
              widget.villaId,
            ).notifier,
          )
              .refresh(widget.villaId);

        },

        child: ListView(

          children: const [

            SizedBox(
              height: 300,
              child: Center(
                child: Text(
                  "No expenses yet",
                ),
              ),
            ),

          ],

        ),

      );

    }


    // =========================================================
    // EXPENSE LIST
    // =========================================================

    return RefreshIndicator(

      onRefresh: () {

        return ref
            .read(
          villaExpensesProvider(
            widget.villaId,
          ).notifier,
        )
            .refresh(widget.villaId);

      },


      child: ListView.builder(

        padding: const EdgeInsets.all(20),


        itemCount:
        state.expenses.length +
            1,


        itemBuilder: (context, index) {


          // ===================================================
          // LOAD MORE BUTTON
          // ===================================================

          if (
          index == state.expenses.length
          ) {

            if (!state.hasMore) {

              return const SizedBox(
                height: 20,
              );

            }


            return Padding(

              padding:
              const EdgeInsets.only(
                top: 10,
                bottom: 20,
              ),

              child: Center(

                child: state.loading

                    ? const CircularProgressIndicator()

                    : ElevatedButton(

                  onPressed: () {

                    ref
                        .read(
                      villaExpensesProvider(
                        widget.villaId,
                      ).notifier,
                    )
                        .loadMore(widget.villaId);

                  },

                  child: const Text(
                    "Load more",
                  ),

                ),

              ),

            );

          }


          // ===================================================
          // EXPENSE
          // ===================================================

          final expense =
          state.expenses[index];


          return ExpenseCard(

            expense: expense,

            onTap: () {

              context.push(
                '/expense-detail',
                extra: expense,
              );

            },

          );

        },

      ),

    );

  }

}