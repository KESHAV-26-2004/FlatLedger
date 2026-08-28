import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_logger.dart';
import '../../../providers/payment_action_provider.dart';
import '../../../models/payment_args.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  final PaymentArgs args;

  const PaymentScreen({super.key, required this.args});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  late TextEditingController amountController;
  bool submitting = false;

  @override
  void initState() {
    super.initState();

    amountController = TextEditingController(
      text: widget.args.remainingAmount.toStringAsFixed(2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final amount = double.tryParse(amountController.text) ?? 0;

    final remaining = widget.args.remainingAmount - amount;

    return Scaffold(
      appBar: AppBar(title: Text("Pay ${widget.args.userName}")),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Container(
              width: double.infinity,

              padding: const EdgeInsets.all(25),

              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),

                color: Theme.of(context).colorScheme.surfaceContainerHighest,
              ),

              child: Column(
                children: [
                  const Text(
                    "REMAINING DUE",

                    style: TextStyle(letterSpacing: 2, color: Colors.grey),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    "₹${widget.args.remainingAmount.toStringAsFixed(2)}",

                    style: const TextStyle(
                      fontSize: 40,

                      fontWeight: FontWeight.bold,

                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            Text(
              "PAYMENT AMOUNT",

              style: TextStyle(color: Colors.grey.shade400, letterSpacing: 1),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: amountController,

              keyboardType: TextInputType.number,

              style: const TextStyle(fontSize: 30),

              decoration: InputDecoration(
                prefixText: "₹ ",

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),

              onChanged: (_) {
                setState(() {});
              },
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        submitting
                            ? null
                            : () {
                              amountController.text = widget
                                  .args
                                  .remainingAmount
                                  .toStringAsFixed(2);

                              setState(() {});
                            },

                    child: Text(
                      "Full ₹${widget.args.remainingAmount.toStringAsFixed(2)}",
                    ),
                  ),
                ),

                const SizedBox(width: 15),

                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        submitting
                            ? null
                            : () {
                              amountController
                                  .text = (widget.args.remainingAmount / 2)
                                  .toStringAsFixed(2);

                              setState(() {});
                            },

                    child: const Text("Half"),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 25),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),

                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,

                      children: [
                        const Text("Paying"),

                        Text("₹${amount.toStringAsFixed(2)}"),
                      ],
                    ),

                    const SizedBox(height: 10),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,

                      children: [
                        const Text("Remaining"),

                        Text(
                          "₹${remaining < 0 ? 0 : remaining.toStringAsFixed(2)}",
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton.icon(
                icon:
                    submitting
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                        : const Icon(Icons.check),

                label: Text(
                  submitting ? "Processing..." : "Confirm Payment",

                  style: const TextStyle(fontSize: 18),
                ),

                onPressed: submitting ? null : _submitPayment,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitPayment() async {
    if (submitting) {
      return;
    }

    final amount = double.tryParse(amountController.text) ?? 0;

    if (amount <= 0 || amount > widget.args.remainingAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enter a valid payment amount.")),
      );
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please log in again.")));
      return;
    }

    setState(() {
      submitting = true;
    });

    try {
      await ref
          .read(paymentActionProvider)
          .makePayment(
            villaId: widget.args.villaId,
            obligations: widget.args.obligations,
            fromUserId: currentUser.uid,
            toUserId: widget.args.userId,
            amount: amount,
          );

      if (!mounted) {
        return;
      }

      Navigator.pop(context, true);
    } catch (e, stack) {
      AppLogger.error("Payment failed", e, stack);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Payment failed. Please try again.")),
      );
    } finally {
      if (mounted) {
        setState(() {
          submitting = false;
        });
      }
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }
}
