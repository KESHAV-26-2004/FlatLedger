import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/role_permissions.dart';
import '../../../../models/payment_args.dart';
import '../../../../models/permission.dart';
import '../../../../models/person_obligation_model.dart';
import '../../../../providers/active_villa_provider.dart';
import '../../../../providers/app_config_provider.dart';
import '../../payment/widgets/payment_transfer_visual.dart';

class PersonActionButton extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isReadOnly =
        ref.watch(appConfigProvider).asData?.value?.readOnlyMode == true;
    final netBalance = theyOwe - youOwe;

    // THEY OWE YOU (credit)
    if (netBalance > 0) {
      return SizedBox(
        width: double.infinity,
        height: 54,
        child: FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            shape: const StadiumBorder(),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          icon: const Icon(Icons.notifications_active_outlined, size: 20),
          label: Text(
            'Request payment ${formatPaymentRupees(netBalance)}',
          ),
          onPressed: null,
        ),
      );
    }

    // YOU OWE THEM
    if (netBalance < 0) {
      final amountToPay = netBalance.abs();
      final ctaBg =
          isDark ? const Color(0xFF4FD1C5) : const Color(0xFF38B2AC);
      final activeRole = ref.watch(activeVillaProvider)?.role;
      final canRecordPayment = activeRole != null &&
          RolePermissions.hasPermission(activeRole, Permission.recordPayment);
      final payDisabled = isReadOnly || !canRecordPayment;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: ctaBg,
                foregroundColor: const Color(0xFF092724),
                disabledBackgroundColor: ctaBg.withValues(alpha: 0.45),
                disabledForegroundColor:
                    const Color(0xFF092724).withValues(alpha: 0.65),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              icon: const Icon(Icons.credit_card_rounded, size: 20),
              label: Text('Pay ${formatPaymentRupees(amountToPay)}'),
              onPressed: payDisabled
                  ? null
                  : () async {
                      final encodedName = Uri.encodeComponent(userName);
                      final result = await context.push(
                        '/villas/$villaId/pay/$userId?name=$encodedName',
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
          ),
          if (isReadOnly || !canRecordPayment) ...[
            const SizedBox(height: 8),
            Text(
              isReadOnly
                  ? 'Payments are paused during maintenance.'
                  : 'Viewers cannot record payments.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: isDark ? Colors.amber.shade300 : Colors.amber.shade900,
              ),
            ),
          ],
        ],
      );
    }

    // SETTLED
    return const SizedBox.shrink();
  }
}
