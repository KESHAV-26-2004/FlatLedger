import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../models/balance_model.dart';
import '../../../../providers/current_user_provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../models/person_detail_args.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

    final list =
        people.values
            .where((person) => person.userId != currentUserId)
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text("BALANCE DETAILS", style: TextStyle(letterSpacing: 2)),

        const SizedBox(height: 15),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),

            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text("PERSON", style: headerStyle)),

                    Expanded(
                      child: Text(
                        "OWES YOU",

                        textAlign: TextAlign.center,

                        style: headerStyle,
                      ),
                    ),

                    Expanded(
                      child: Text(
                        "YOU OWE",

                        textAlign: TextAlign.center,

                        style: headerStyle,
                      ),
                    ),
                  ],
                ),

                const Divider(),

                if (list.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),

                    child: Text("No balance yet"),
                  )
                else
                  ...list.map((person) {
                    return Consumer(
                      builder: (context, ref, child) {
                        final user = ref.watch(userByIdProvider(person.userId));

                        return user.when(
                          loading: () {
                            return const Padding(
                              padding: EdgeInsets.all(12),

                              child: CircularProgressIndicator(),
                            );
                          },

                          error: (_, __) {
                            return const SizedBox();
                          },

                          data: (profile) {
                            if (profile == null) {
                              return const SizedBox();
                            }

                            return InkWell(
                              onTap: () {
                                context.push(
                                  '/person-detail',

                                  extra: PersonDetailArgs(
                                    userId: person.userId,

                                    name: profile.name,
                                  ),
                                );
                              },

                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),

                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Consumer(
                                        builder: (context, ref, child) {
                                          final user = ref.watch(
                                            userByIdProvider(person.userId),
                                          );

                                          return user.when(
                                            loading: () {
                                              return const Text("Loading...");
                                            },

                                            error: (_, __) {
                                              return Text(
                                                person.userId.substring(0, 5),
                                              );
                                            },

                                            data: (profile) {
                                              return Text(
                                                profile?.name ?? "Unknown",

                                                style: const TextStyle(
                                                  fontSize: 18,

                                                  fontWeight: FontWeight.w600,
                                                ),
                                              );
                                            },
                                          );
                                        },
                                      ),
                                    ),

                                    Expanded(
                                      child: Text(
                                        person.owesMe > 0
                                            ? "₹${person.owesMe.toStringAsFixed(0)}"
                                            : "-",

                                        textAlign: TextAlign.center,

                                        style: const TextStyle(
                                          fontSize: 18,

                                          color: Colors.green,

                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),

                                    Expanded(
                                      child: Text(
                                        person.iOwe > 0
                                            ? "₹${person.iOwe.toStringAsFixed(0)}"
                                            : "-",

                                        textAlign: TextAlign.center,

                                        style: const TextStyle(
                                          fontSize: 18,

                                          color: Colors.red,

                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static const headerStyle = TextStyle(
    fontWeight: FontWeight.bold,

    fontSize: 16,
  );
}
