import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../../models/balance_model.dart';
import '../../../../models/person_detail_args.dart';
import '../../../../providers/active_villa_provider.dart';
import '../../../../providers/current_user_provider.dart';

class PeopleBalanceSection extends StatelessWidget {
  final VillaBalanceSummary summary;

  const PeopleBalanceSection({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final Map<String, PersonBalanceModel> people = {};

    for (final person in summary.peopleWhoOweMe) {
      people[person.userId] = person;
    }

    for (final person in summary.peopleIOwe) {
      if (people.containsKey(person.userId)) {
        final old = people[person.userId]!;
        people[person.userId] = PersonBalanceModel(
          userId: person.userId,
          owesMe: old.owesMe,
          iOwe: person.iOwe,
        );
      } else {
        people[person.userId] = person;
      }
    }

    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final list = people.values
        .where((person) => person.userId != currentUserId)
        .toList();

    final isLight = Theme.of(context).brightness == Brightness.light;
    final secondaryColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final positiveColor = isLight ? Colors.green.shade700 : Colors.greenAccent;
    final negativeColor = isLight ? Colors.red.shade700 : Colors.redAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Balance details",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: list.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: Text("No balance yet")),
                )
              : Column(
                  children: [
                    for (var i = 0; i < list.length; i++) ...[
                      Consumer(
                        builder: (context, ref, _) {
                          final person = list[i];
                          final user = ref.watch(userByIdProvider(person.userId));

                          return user.when(
                            loading: () => const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  ShimmerSkeleton.circle(size: 38),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: ShimmerSkeleton(width: 100, height: 14),
                                  ),
                                  SizedBox(width: 16),
                                  ShimmerSkeleton(width: 72, height: 14),
                                ],
                              ),
                            ),
                            error: (_, __) => const SizedBox(),
                            data: (profile) {
                              if (profile == null) return const SizedBox();

                              final net = person.owesMe - person.iOwe;
                              final isOwedToMe = net >= 0;
                              final displayAmt = net.abs();

                              return InkWell(
                                borderRadius: BorderRadius.vertical(
                                  top: i == 0
                                      ? const Radius.circular(20)
                                      : Radius.zero,
                                  bottom: i == list.length - 1
                                      ? const Radius.circular(20)
                                      : Radius.zero,
                                ),
                                onTap: () {
                                  final villaId =
                                      ref.read(activeVillaProvider)?.villa.id ?? '';
                                  final encodedName =
                                      Uri.encodeComponent(profile.name);
                                  context.push(
                                    '/villas/$villaId/people/${person.userId}?name=$encodedName',
                                    extra: PersonDetailArgs(
                                      userId: person.userId,
                                      name: profile.name,
                                    ),
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 13,
                                  ),
                                  child: Row(
                                    children: [
                                      UserAvatar(
                                        name: profile.name,
                                        photoUrl: profile.photoUrl,
                                        radius: 19,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          profile.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (displayAmt < 0.01)
                                        Text(
                                          "Settled",
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: secondaryColor,
                                          ),
                                        )
                                      else ...[
                                        Text(
                                          isOwedToMe ? "Owes you" : "You owe",
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: secondaryColor,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          "₹${displayAmt.toStringAsFixed(0)}",
                                          style: TextStyle(
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w700,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                            color: isOwedToMe
                                                ? positiveColor
                                                : negativeColor,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                      if (i < list.length - 1)
                        const Divider(height: 1, indent: 68),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
