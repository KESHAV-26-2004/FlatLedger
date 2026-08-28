import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../models/payment_args.dart';
import '../../../../models/person_obligation_model.dart';

class PersonActionButton extends StatelessWidget {
  final double theyOwe;

  final double youOwe;

  final List<PersonObligationModel> obligations;

  final String villaId;

  final String userId;

  final String userName;

  final VoidCallback? onPaymentDone;

  const PersonActionButton({
    super.key,

    required this.theyOwe,

    required this.youOwe,

    required this.obligations,

    required this.villaId,

    required this.userId,

    required this.userName,

    required this.onPaymentDone,
  });

  @override
  Widget build(BuildContext context) {
    final netBalance = theyOwe - youOwe;

    // ===========================================================
    // THEY OWE YOU
    // ===========================================================

    if (netBalance > 0) {
      return SizedBox(
        width: double.infinity,

        child: ElevatedButton.icon(
          icon: const Icon(Icons.notifications_active),

          label: Text("Request Payment ₹${netBalance.toStringAsFixed(2)}"),

          onPressed: null,
        ),
      );
    }

    // ===========================================================
    // YOU OWE THEM
    // ===========================================================

    if (netBalance < 0) {
      final amountToPay = netBalance.abs();

      return SizedBox(
        width: double.infinity,

        child: ElevatedButton.icon(
          icon: const Icon(Icons.payment),

          label: Text("Pay ₹${amountToPay.toStringAsFixed(2)}"),

          onPressed: () async {
            final result = await context.push(
              '/payment',

              extra: PaymentArgs(
                obligations: obligations,

                userId: userId,

                userName: userName,

                remainingAmount: amountToPay,

                villaId: villaId,
              ),
            );

            if (result == true) {
              onPaymentDone?.call();
            }
          },
        ),
      );
    }

    // ===========================================================
    // SETTLED
    // ===========================================================

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(15),

      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),

        color: Colors.green.withOpacity(.15),
      ),

      child: const Center(
        child: Text(
          "Balance Settled ✓",

          style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
