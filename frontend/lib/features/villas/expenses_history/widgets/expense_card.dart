import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/date_utils.dart';
import '../../../../models/expense_model.dart';
import '../../../../providers/current_user_provider.dart';
import 'expense_ui_helpers.dart';

class ExpenseCard extends ConsumerWidget {
  final ExpenseModel expense;
  final VoidCallback onTap;
  final bool showFullDate;
  final String? payerNameOverride;

  const ExpenseCard({
    super.key,
    required this.expense,
    required this.onTap,
    this.showFullDate = false,
    this.payerNameOverride,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visual = resolveExpenseVisual(expense);
    final muted = isDark ? const Color(0xFFA0AEC0) : const Color(0xFF576881);
    final red = isDark ? const Color(0xFFFC9295) : const Color(0xFFB93645);

    String payerText;
    if (payerNameOverride != null && payerNameOverride!.isNotEmpty) {
      payerText = payerNameOverride!;
    } else {
      final payer = ref.watch(userByIdProvider(expense.paidBy));
      payerText = payer.when(
        loading: () => '...',
        error: (_, __) => 'Member',
        data: (user) => (user?.name.isNotEmpty ?? false) ? user!.name : 'Member',
      );
    }

    final timestampText = showFullDate
        ? formatExactExpenseDateTime(expense.createdAt)
        : AppDateUtils.formatTime(expense.createdAt);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              ExpenseIconBadge(style: visual, size: 42, iconSize: 21),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      expense.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.35,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Paid by $payerText',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      timestampText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatExpenseAmount(expense.amount),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.3,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: expense.isVoided ? muted : null,
                      decoration: expense.isVoided
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      decorationThickness: 1.4,
                    ),
                  ),
                  if (expense.isVoided) ...[
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: red.withValues(alpha: 0.11),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'REVOKED',
                        style: TextStyle(
                          color: red,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
