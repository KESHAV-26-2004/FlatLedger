import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../personal_settings/personal_settings_screen.dart';

class QuickActions extends StatelessWidget {

  final String villaId;

  const QuickActions({
    super.key,
    required this.villaId,
  });

  @override
  Widget build(BuildContext context) {

    final actions = [

      (
      Icons.add,
      "Add",
          () {
        context.push(
          '/add-expense',
        );
      },
      ),

      (
      Icons.receipt_long,
      "Expenses",
          () {
        context.push(
          '/expense-history',
          extra: villaId,
        );
      },
      ),

      (
      Icons.link,
      "Invite",
          () {
        context.push(
          '/invite-member',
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

        final isLogout =
            item.$2 == "Logout";

        return Expanded(
          child: Padding(
            padding:
            const EdgeInsets.symmetric(
              horizontal: 5,
            ),

            child: Card(
              child: SizedBox(
                height: 90,

                child: InkWell(
                  borderRadius:
                  BorderRadius.circular(12),

                  onTap: item.$3,

                  child: Column(
                    mainAxisAlignment:
                    MainAxisAlignment.center,

                    children: [

                      Icon(
                        item.$1,
                        color: isLogout
                            ? Theme.of(context)
                            .colorScheme
                            .error
                            : null,
                      ),

                      const SizedBox(
                        height: 8,
                      ),

                      Text(
                        item.$2,
                        style: isLogout
                            ? TextStyle(
                          color:
                          Theme.of(context)
                              .colorScheme
                              .error,
                          fontWeight:
                          FontWeight.w600,
                        )
                            : null,
                      ),

                    ],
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