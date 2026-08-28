import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/active_villa_provider.dart';
import '../../../providers/villa_members_provider.dart';
import '../../../providers/expense_action_provider.dart';
import '../../../models/expense_split_model.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({
    super.key,
  });

  @override
  ConsumerState<AddExpenseScreen> createState() =>
      _AddExpenseScreenState();
}

class _AddExpenseScreenState
    extends ConsumerState<AddExpenseScreen> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();
  final descriptionController = TextEditingController();

  String? selectedPaidBy;

  final Set<String> selectedMembers = {};

  final Map<String, TextEditingController> exactAmountControllers = {};

  SplitType selectedSplitType = SplitType.equal;

  bool loading = false;

  Future<void> createExpense() async {
    final villa = ref.read(activeVillaProvider);

    if (villa == null) {
      return;
    }

    if (titleController.text.trim().isEmpty ||
        amountController.text.trim().isEmpty ||
        selectedPaidBy == null ||
        selectedMembers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Fill all required fields"),
        ),
      );

      return;
    }

    final amount = double.tryParse(
      amountController.text.trim(),
    );

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Enter a valid amount"),
        ),
      );

      return;
    }

    Map<String, double>? exactAmounts;

    if (selectedSplitType == SplitType.exact) {
      exactAmounts = {};

      double total = 0;

      for (final userId in selectedMembers) {
        final controller = exactAmountControllers[userId];

        final value = double.tryParse(
          controller?.text.trim() ?? '',
        );

        if (value == null || value < 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Enter a valid amount for everyone"),
            ),
          );

          return;
        }

        exactAmounts[userId] = value;
        total += value;
      }

      // Small tolerance for floating-point arithmetic.
      if ((total - amount).abs() > 0.01) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Exact amounts must add up to ₹${amount.toStringAsFixed(2)}",
            ),
          ),
        );

        return;
      }
    }

    setState(() {
      loading = true;
    });

    try {
      await ref
          .read(expenseActionProvider)
          .createExpense(
        villaId: villa.villa.id,
        title: titleController.text.trim(),
        description: descriptionController.text.trim(),
        amount: amount,
        paidBy: selectedPaidBy!,
        splitUsers: selectedMembers.toList(),
        splitType: selectedSplitType,
        exactAmounts: exactAmounts,
      );

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  void updateExactControllers(List<dynamic> members) {
    for (final member in members) {
      final userId = member.user.id;

      if (selectedMembers.contains(userId)) {
        exactAmountControllers.putIfAbsent(
          userId,
              () => TextEditingController(),
        );
      }
    }

    final idsToRemove = exactAmountControllers.keys
        .where((id) => !selectedMembers.contains(id))
        .toList();

    for (final id in idsToRemove) {
      exactAmountControllers[id]?.dispose();
      exactAmountControllers.remove(id);
    }
  }

  double get exactTotal {
    double total = 0;

    for (final controller in exactAmountControllers.values) {
      total += double.tryParse(controller.text) ?? 0;
    }

    return total;
  }

  @override
  Widget build(BuildContext context) {
    final members = ref.watch(villaMembersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Add Expense"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: members.when(
          loading: () => const Center(
            child: CircularProgressIndicator(),
          ),
          error: (e, _) => Center(
            child: Text(e.toString()),
          ),
          data: (memberList) {
            updateExactControllers(memberList);

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: "Title *",
                    ),
                  ),

                  const SizedBox(height: 15),

                  TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) {
                      setState(() {});
                    },
                    decoration: const InputDecoration(
                      labelText: "Amount *",
                    ),
                  ),

                  const SizedBox(height: 15),

                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: "Description",
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    "Paid By",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  DropdownButton<String>(
                    value: selectedPaidBy,
                    hint: const Text("Select member"),
                    items: memberList.map((member) {
                      return DropdownMenuItem(
                        value: member.user.id,
                        child: Text(member.user.name),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;

                      setState(() {
                        selectedPaidBy = value;
                        selectedMembers.add(value);
                      });
                    },
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    "Split Type",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  SegmentedButton<SplitType>(
                    segments: const [
                      ButtonSegment<SplitType>(
                        value: SplitType.equal,
                        label: Text("Equal"),
                      ),
                      ButtonSegment<SplitType>(
                        value: SplitType.exact,
                        label: Text("Exact"),
                      ),
                    ],
                    selected: {selectedSplitType},
                    onSelectionChanged: (selection) {
                      setState(() {
                        selectedSplitType = selection.first;

                        if (selectedSplitType == SplitType.exact) {
                          for (final userId in selectedMembers) {
                            exactAmountControllers.putIfAbsent(
                              userId,
                                  () => TextEditingController(),
                            );
                          }
                        }
                      });
                    },
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    "Split Between",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  ...memberList.map((member) {
                    final userId = member.user.id;

                    final isSelected =
                    selectedMembers.contains(userId);

                    return CheckboxListTile(
                      title: Text(
                        member.user.name,
                      ),
                      value: isSelected,
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            selectedMembers.add(userId);

                            if (selectedSplitType == SplitType.exact) {
                              exactAmountControllers.putIfAbsent(
                                userId,
                                    () => TextEditingController(),
                              );
                            }
                          } else {
                            // Keep the person who paid in the split.
                            selectedMembers.remove(userId);

                            exactAmountControllers[userId]?.dispose();
                            exactAmountControllers.remove(userId);
                          }
                        });
                      },
                    );
                  }),

                  const SizedBox(height: 15),

                  if (selectedSplitType == SplitType.equal &&
                      selectedMembers.isNotEmpty &&
                      amountController.text.isNotEmpty)
                    Text(
                      "Each person pays approximately: ₹"
                          "${(
                          (double.tryParse(
                            amountController.text,
                          ) ??
                              0) /
                              selectedMembers.length
                      ).toStringAsFixed(2)}",
                    ),

                  if (selectedSplitType == SplitType.exact &&
                      selectedMembers.isNotEmpty) ...[
                    const SizedBox(height: 10),

                    const Text(
                      "Enter amount for each person",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    ...memberList
                        .where(
                          (member) =>
                          selectedMembers.contains(
                            member.user.id,
                          ),
                    )
                        .map((member) {
                      final controller =
                      exactAmountControllers[member.user.id]!;

                      return Padding(
                        padding: const EdgeInsets.only(
                          bottom: 12,
                        ),
                        child: TextField(
                          controller: controller,
                          keyboardType:
                          const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) {
                            setState(() {});
                          },
                          decoration: InputDecoration(
                            labelText:
                            "${member.user.name}'s amount",
                            prefixText: "₹ ",
                          ),
                        ),
                      );
                    }),

                    Text(
                      "Entered: ₹${exactTotal.toStringAsFixed(2)}"
                          " / ₹${(double.tryParse(amountController.text) ?? 0).toStringAsFixed(2)}",
                    ),
                  ],

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                      loading ? null : createExpense,
                      child: loading
                          ? const CircularProgressIndicator()
                          : const Text("Create Expense"),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    descriptionController.dispose();

    for (final controller
    in exactAmountControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }
}