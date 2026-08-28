import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/payment_model.dart';
import '../../../../models/person_detail_args.dart';
import '../../../../providers/active_villa_provider.dart';
import '../../../../providers/personal_ledger_provider.dart';
import 'widgets/person_action_button.dart';

class PersonDetailScreen extends ConsumerStatefulWidget {
  final PersonDetailArgs args;

  const PersonDetailScreen({
    super.key,
    required this.args,
  });

  @override
  ConsumerState<PersonDetailScreen> createState() => _PersonDetailScreenState();
}

class _PersonDetailScreenState extends ConsumerState<PersonDetailScreen> {
  PersonLedgerArgs? _currentArgs() {
    final activeVilla = ref.read(activeVillaProvider);
    final currentUser = FirebaseAuth.instance.currentUser;

    if (activeVilla == null || currentUser == null) {
      return null;
    }

    return PersonLedgerArgs(
      villaId: activeVilla.villa.id,
      currentUserId: currentUser.uid,
      otherUserId: widget.args.userId,
      name: widget.args.name,
    );
  }

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      final ledgerArgs = _currentArgs();
      if (ledgerArgs != null) {
        ref
            .read(personPaymentTransactionsProvider.notifier)
            .loadInitial(ledgerArgs);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeVilla = ref.watch(activeVillaProvider);

    if (activeVilla == null) {
      return const Scaffold(
        body: Center(
          child: Text("No villa selected"),
        ),
      );
    }

    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(
          child: Text("User not logged in"),
        ),
      );
    }

    final ledgerArgs = PersonLedgerArgs(
      villaId: activeVilla.villa.id,
      currentUserId: currentUser.uid,
      otherUserId: widget.args.userId,
      name: widget.args.name,
    );

    final ledger = ref.watch(personalLedgerProvider(ledgerArgs));
    final transactionState = ref.watch(personPaymentTransactionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Person Balance"),
        actions: [
          IconButton(
            tooltip: "Refresh",
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _refresh(ledgerArgs);
            },
          ),
        ],
      ),
      body: ledger.when(
        loading: () {
          return const Center(
            child: CircularProgressIndicator(),
          );
        },
        error: (e, _) {
          return Center(
            child: Text(e.toString()),
          );
        },
        data: (data) {
          final summary = data.summary;

          return RefreshIndicator(
            onRefresh: () {
              return _refresh(ledgerArgs);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        child: Text(
                          data.name[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 15),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data.name,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text(
                            "Villa Member",
                            style: TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                    ),
                    child: Column(
                      children: [
                        const Text(
                          "NET BALANCE",
                          style: TextStyle(
                            letterSpacing: 2,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          summary.netBalance >= 0
                              ? "+₹${summary.netBalance.toStringAsFixed(2)}"
                              : "-₹${summary.netBalance.abs().toStringAsFixed(2)}",
                          style: TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                            color:
                                summary.netBalance >= 0
                                    ? Colors.green
                                    : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  Row(
                    children: [
                      Expanded(
                        child: _amountCard(
                          context,
                          "THEY OWE YOU",
                          summary.theyOwe,
                          Colors.green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _amountCard(
                          context,
                          "YOU OWE",
                          summary.youOwe,
                          Colors.red,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  PersonActionButton(
                    theyOwe: summary.theyOwe,
                    youOwe: summary.youOwe,
                    obligations: data.obligations,
                    villaId: activeVilla.villa.id,
                    userId: data.userId,
                    userName: data.name,
                    onPaymentDone: () {
                      _refresh(ledgerArgs);
                    },
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    "TRANSACTIONS",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  _paymentTransactions(
                    transactionState,
                    ledgerArgs,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _refresh(PersonLedgerArgs ledgerArgs) async {
    ref.invalidate(personalLedgerProvider(ledgerArgs));
    await ref
        .read(personPaymentTransactionsProvider.notifier)
        .refresh(ledgerArgs);
  }

  Widget _paymentTransactions(
    PersonPaymentTransactionsState state,
    PersonLedgerArgs ledgerArgs,
  ) {
    if (state.loading && state.payments.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (state.payments.isEmpty) {
      return const Text("No transactions");
    }

    return Column(
      children: [
        ...state.payments.map(
          (payment) {
            return _paymentTile(
              payment,
              ledgerArgs,
            );
          },
        ),
        if (state.hasMore)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child:
                  state.loading
                      ? const CircularProgressIndicator()
                      : TextButton.icon(
                        onPressed: () {
                          ref
                              .read(personPaymentTransactionsProvider.notifier)
                              .loadMore(ledgerArgs);
                        },
                        icon: const Icon(Icons.keyboard_arrow_down),
                        label: const Text("Load More"),
                      ),
            ),
          ),
      ],
    );
  }

  Widget _paymentTile(
    PaymentModel payment,
    PersonLedgerArgs ledgerArgs,
  ) {
    final isOutgoing = payment.fromUserId == ledgerArgs.currentUserId;

    return Card(
      child: ListTile(
        leading: const CircleAvatar(
          child: Icon(
            Icons.payments,
          ),
        ),
        title: const Text("Payment"),
        subtitle: Text(
          isOutgoing ? "You paid ${ledgerArgs.name}" : "${ledgerArgs.name} paid you",
        ),
        trailing: Text(
          "₹${payment.amount.toStringAsFixed(2)}",
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _amountCard(
    BuildContext context,
    String title,
    double amount,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: color.withOpacity(.12),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "₹${amount.toStringAsFixed(2)}",
            style: TextStyle(
              fontSize: 22,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
