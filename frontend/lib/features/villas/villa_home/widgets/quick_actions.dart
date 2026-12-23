import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/role_permissions.dart';
import '../../../../core/widgets/liquid_glass.dart';
import '../../../../models/permission.dart';
import '../../../../providers/active_villa_provider.dart';
import '../../../../providers/app_config_provider.dart';
import '../../../personal_settings/personal_settings_screen.dart';

class QuickActions extends ConsumerWidget {

  final String villaId;

  const QuickActions({
    super.key,
    required this.villaId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isReadOnly =
        ref.watch(appConfigProvider).asData?.value?.readOnlyMode == true;
    final activeRole = ref.watch(activeVillaProvider)?.role;
    final canAddExpense = activeRole != null &&
        RolePermissions.hasPermission(activeRole, Permission.createExpense);

    final actions = [

      (
      Icons.add,
      "Add",
      (isReadOnly || !canAddExpense)
          ? null
          : () {
              context.push(
                '/villas/$villaId/add-expense',
              );
            },
      ),

      (
      Icons.receipt_long,
      "Expenses",
          () {
        context.push(
          '/villas/$villaId/expenses',
        );
      },
      ),

      (
      Icons.link,
      "Invite",
          () {
        context.push(
          '/villas/$villaId/invite',
        );
      },
      ),

      (
      Icons.logout,
      "Logout",
          () {
        context.push(
          '/personal-settings',
          extra:
          PersonalSettingHighlight.logout,
        );
      },
      ),

    ];

    return Row(
      mainAxisAlignment:
      MainAxisAlignment.spaceBetween,

      children:
      actions.map((item) {

        final isAdd = item.$2 == "Add";
        final isLogout = item.$2 == "Logout";
        final isDisabled = item.$3 == null;
        final scheme = Theme.of(context).colorScheme;
        final fgColor = isAdd
            ? scheme.onPrimary
            : (isLogout ? scheme.error : scheme.onSurface);

        return Expanded(
          child: Padding(
            padding:
            const EdgeInsets.symmetric(
              horizontal: 4,
            ),

            child: Opacity(
              opacity: isDisabled ? 0.45 : 1.0,
              child: TactilePressScale(
                borderRadius: BorderRadius.circular(18),
                onTap: item.$3,
                child: Card(
                  margin: EdgeInsets.zero,
                  color: isAdd ? scheme.primary : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: isAdd
                        ? BorderSide.none
                        : BorderSide(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? const Color(0x1AFFFFFF)
                                : scheme.outline,
                          ),
                  ),
                  child: SizedBox(
                    height: 64,
                    child: Column(
                      mainAxisAlignment:
                      MainAxisAlignment.center,

                      children: [

                        Icon(
                          item.$1,
                          size: 22,
                          color: fgColor,
                        ),

                        const SizedBox(
                          height: 5,
                        ),

                        Text(
                          item.$2,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: fgColor,
                            fontWeight: (isAdd || isLogout)
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),

                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

      }).toList(),
    );
  }
}