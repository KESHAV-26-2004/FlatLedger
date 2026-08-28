import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../providers/active_villa_provider.dart';
import '../../personal_settings/personal_settings_screen.dart';

class VillaSettingsScreen extends ConsumerWidget {
  const VillaSettingsScreen({
    super.key,
  });

  @override
  Widget build(
      BuildContext context,
      WidgetRef ref,
      ) {
    final activeVilla = ref.watch(activeVillaProvider);

    final villa = activeVilla?.villa;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [

        // =========================================================
        // VILLA INFORMATION
        // =========================================================

        const Text(
          "Villa",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        _VillaInformationCard(
          villaName: villa?.name ?? "Villa",
          villaId: villa?.id ?? "",
        ),

        const SizedBox(height: 30),

        // =========================================================
        // RELATED SETTINGS
        // =========================================================

        const Text(
          "Related settings",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        Card(
          child: Column(
            children: [

              ListTile(
                leading: const Icon(
                  Icons.palette_outlined,
                ),

                title: const Text(
                  "Appearance",
                ),

                subtitle: const Text(
                  "Theme and display preferences",
                ),

                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                ),

                onTap: () {
                  context.push(
                    '/personal-settings',
                    extra: PersonalSettingHighlight.appearance,
                  );
                },
              ),

              const Divider(
                height: 1,
              ),

              ListTile(
                leading: const Icon(
                  Icons.person_outline,
                ),

                title: const Text(
                  "Profile & account",
                ),

                subtitle: const Text(
                  "Manage your personal information",
                ),

                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                ),

                onTap: () {
                  context.push(
                    '/personal-settings',
                    extra: PersonalSettingHighlight.profile,
                  );
                },
              ),

            ],
          ),
        ),

        const SizedBox(height: 20),

        const Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 4,
          ),
          child: Text(
            "These settings belong to your personal account and apply across your FlatLedger experience.",
            style: TextStyle(
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}


// =============================================================
// VILLA INFORMATION CARD
// =============================================================

class _VillaInformationCard extends StatelessWidget {

  final String villaName;
  final String villaId;

  const _VillaInformationCard({
    required this.villaName,
    required this.villaId,
  });

  @override
  Widget build(BuildContext context) {

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [

            Row(
              children: [

                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.12),

                    borderRadius:
                    BorderRadius.circular(14),
                  ),

                  child: Icon(
                    Icons.home_rounded,
                    color: Theme.of(context)
                        .colorScheme
                        .primary,
                    size: 28,
                  ),
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [

                      Text(
                        villaName,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 4),

                      const Text(
                        "Your active villa",
                        style: TextStyle(
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (villaId.isNotEmpty) ...[

              const SizedBox(height: 18),

              const Divider(
                height: 1,
              ),

              const SizedBox(height: 14),

              Row(
                children: [

                  const Icon(
                    Icons.tag_outlined,
                    size: 18,
                  ),

                  const SizedBox(width: 10),

                  const Text(
                    "Villa ID",
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const Spacer(),

                  Flexible(
                    child: Text(
                      villaId,
                      overflow:
                      TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}