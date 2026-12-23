import 'dart:convert';
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'expense_motion.dart';
import 'package:uuid/uuid.dart';

import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../models/expense_split_model.dart';
import '../../../models/villa_member_model.dart';
import '../../../providers/active_villa_provider.dart';
import '../../../providers/expense_action_provider.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/refresh_provider.dart';
import '../../../providers/villa_members_provider.dart';
import '../../../services/api_client.dart';
import '../../../services/local_cache_service.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();
  final descriptionController = TextEditingController();

  String? selectedPaidBy;

  final Set<String> selectedMembers = {};

  final Map<String, TextEditingController> exactAmountControllers = {};
  final Map<String, TextEditingController> shareControllers = {};

  SplitType selectedSplitType = SplitType.equal;

  bool loading = false;
  ExpenseMotion? _motion;

  Future<void> createExpense() async {
    if (loading || _motion != null) return;
    final villa = ref.read(activeVillaProvider);

    if (villa == null) {
      return;
    }

    if (titleController.text.trim().isEmpty ||
        amountController.text.trim().isEmpty ||
        selectedPaidBy == null ||
        selectedMembers.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Fill all required fields")));

      return;
    }

    final amount = double.tryParse(amountController.text.trim());

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Enter a valid amount")));

      return;
    }

    Map<String, double>? exactAmounts;
    Map<String, double>? shares;

    if (selectedSplitType == SplitType.exact) {
      exactAmounts = {};

      double total = 0;

      for (final userId in selectedMembers) {
        final controller = exactAmountControllers[userId];

        final value = double.tryParse(controller?.text.trim() ?? '');

        if (value == null || value < 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Enter a valid amount for everyone")),
          );

          return;
        }

        exactAmounts[userId] = value;
        total += value;
      }

      // Small tolerance for floating-point arithmetic.
      if ((total * 100).round() != (amount * 100).round()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Exact amounts must add up to ₹${amount.toStringAsFixed(2)}",
            ),
          ),
        );

        return;
      }
    } else if (selectedSplitType == SplitType.shares) {
      shares = {};

      for (final userId in selectedMembers) {
        final controller = shareControllers[userId];

        final value = double.tryParse(controller?.text.trim() ?? '');

        if (value == null || value <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Each person must have at least 1 share"),
            ),
          );

          return;
        }

        shares[userId] = value;
      }
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final localCache = LocalCacheService();
    final title = titleController.text.trim();
    final description = descriptionController.text.trim();
    final payer = selectedPaidBy!;
    final participants = selectedMembers.toList();
    final split = selectedSplitType;
    final details = jsonEncode([
      uid,
      villa.villa.id,
      title,
      description,
      amount,
      payer,
      participants,
      split.name,
      exactAmounts,
      shares,
    ]);
    FocusScope.of(context).unfocus();
    setState(() => loading = true);
    final villaId = villa.villa.id;
    bool active() =>
        mounted &&
        FirebaseAuth.instance.currentUser?.uid == uid &&
        ref.read(activeVillaProvider)?.villa.id == villaId;
    void ensureActive() {
      if (!active()) {
        throw const ApiException(
          statusCode: 401,
          message: 'Please reopen this villa.',
        );
      }
    }

    try {
      final pending = await localCache.findPendingExpenseKey(uid, details);
      final key = pending ?? const Uuid().v4();
      final started =
          pending == null
              ? DateTime.now()
              : DateTime.fromMillisecondsSinceEpoch(
                await localCache.expenseAttemptTime(uid, key),
              );
      ensureActive();
      if (pending == null) {
        await localCache.savePendingExpense(
          uid,
          key: key,
          villaId: villaId,
          title: title,
          amountPaise: (amount * 100).round(),
          details: details,
        );
      }
      if (!active()) return;
      final people =
          ref
              .read(villaMembersProvider)
              .asData
              ?.value
              .where((m) => participants.contains(m.user.id))
              .toList() ??
          <VillaMemberModel>[];
      var confirmed = false;
      setState(
        () =>
            _motion = ExpenseMotion(
              title: title,
              amount: amount,
              started: started,
              resume: pending != null,
              villa: villa.villa.name,
              participants: people,
              count: participants.length,
              split: switch (split) {
                SplitType.equal => 'Equal split',
                SplitType.exact => 'Exact amounts',
                SplitType.shares => 'By shares',
                SplitType.percentage => 'By percentage',
                SplitType.oneToOne => '1-to-1 split',
              },
              each:
                  split == SplitType.equal &&
                          participants.isNotEmpty &&
                          (amount * 100).round() % participants.length == 0
                      ? amount / participants.length
                      : null,
              submit: () async {
                ensureActive();
                try {
                  await ref
                      .read(expenseActionProvider)
                      .createExpense(
                        villaId: villaId,
                        title: title,
                        description: description,
                        amount: amount,
                        paidBy: payer,
                        splitUsers: participants,
                        splitType: split,
                        exactAmounts: exactAmounts,
                        shares: shares,
                        idempotencyKey: key,
                      );
                } on ApiException catch (e) {
                  if (e.statusCode == 400 || e.statusCode == 422) {
                    await localCache.clearPendingExpense(uid, key: key);
                  }
                  rethrow;
                }
              },
              check: () {
                ensureActive();
                return ref
                    .read(expenseRepositoryProvider)
                    .checkExpenseRecorded(
                      villaId: villaId,
                      idempotencyKey: key,
                    );
              },
              onConfirmed: (recovered) {
                confirmed = true;
                unawaited(localCache.clearPendingExpense(uid, key: key));
                if (recovered && active()) {
                  ref
                      .read(appRefreshProvider)
                      .afterExpenseCreated(
                        villaId: villaId,
                        currentUserId: uid,
                        paidBy: payer,
                        splitUsers: participants,
                      );
                }
              },
              onClose: () {
                if (confirmed) {
                  Navigator.pop(context);
                } else {
                  setState(() => _motion = null);
                }
              },
              onExpiredReview:
                  () =>
                      unawaited(localCache.clearPendingExpense(uid, key: key)),
              openHistory:
                  () => context.pushReplacement('/villas/$villaId/expenses'),
            ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not prepare this expense. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void updateControllers(List<VillaMemberModel> members) {
    for (final member in members) {
      final userId = member.user.id;

      if (selectedMembers.contains(userId)) {
        if (selectedSplitType == SplitType.exact) {
          exactAmountControllers.putIfAbsent(
            userId,
            () => TextEditingController(),
          );
        } else if (selectedSplitType == SplitType.shares) {
          shareControllers.putIfAbsent(
            userId,
            () => TextEditingController(text: "1"),
          );
        }
      }
    }

    final exactToRemove = exactAmountControllers.keys
        .where((id) => !selectedMembers.contains(id))
        .toList();

    for (final id in exactToRemove) {
      exactAmountControllers[id]?.dispose();
      exactAmountControllers.remove(id);
    }

    final sharesToRemove = shareControllers.keys
        .where((id) => !selectedMembers.contains(id))
        .toList();

    for (final id in sharesToRemove) {
      shareControllers[id]?.dispose();
      shareControllers.remove(id);
    }
  }

  double get exactTotal {
    double total = 0;

    for (final controller in exactAmountControllers.values) {
      total += double.tryParse(controller.text) ?? 0;
    }

    return total;
  }

  double get totalShares {
    double total = 0;

    for (final userId in selectedMembers) {
      final controller = shareControllers[userId];
      final val = double.tryParse(controller?.text.trim() ?? '') ?? 0;
      total += val;
    }

    return total;
  }

  double getMemberShareAmount(String userId, double totalAmount) {
    final tShares = totalShares;
    if (tShares <= 0) return 0;

    final controller = shareControllers[userId];
    final userShares = double.tryParse(controller?.text.trim() ?? '') ?? 0;

    return totalAmount * (userShares / tShares);
  }

  @override
  Widget build(BuildContext context) {
    if (_motion != null) return _motion!;
    final members = ref.watch(villaMembersProvider);
    final activeVilla = ref.watch(activeVillaProvider);
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(activeVilla?.villa.name ?? ""),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: members.when(
          loading: () => const Column(
            children: [
              ShimmerListCard(height: 92),
              SizedBox(height: 16),
              ShimmerSkeleton(width: double.infinity, height: 54),
              SizedBox(height: 12),
              ShimmerListCard(),
              SizedBox(height: 10),
              ShimmerListCard(),
            ],
          ),
          error: (e, _) => Center(
            child: Text(e.toString()),
          ),
          data: (memberList) {
            updateControllers(memberList);

            final enteredAmount =
                double.tryParse(amountController.text.trim()) ?? 0;
            final perPersonEqual = selectedMembers.isNotEmpty && enteredAmount > 0
                ? enteredAmount / selectedMembers.length
                : 0.0;

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Add Expense",
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Column(
                      children: [
                        Text(
                          "AMOUNT *",
                          style: TextStyle(
                            fontSize: 11.5,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              "₹",
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            IntrinsicWidth(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minWidth: 72,
                                  maxWidth: 240,
                                ),
                                child: TextField(
                                  controller: amountController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  textAlign: TextAlign.center,
                                  onChanged: (_) => setState(() {}),
                                  style: const TextStyle(
                                    fontSize: 38,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                  decoration: InputDecoration(
                                    hintText: "0",
                                    hintStyle: TextStyle(
                                      color: scheme.onSurfaceVariant
                                          .withValues(alpha: 0.45),
                                    ),
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: "Title *",
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: "Description (optional)",
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Text(
                        "Paid by",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedPaidBy,
                          hint: const Text("Select member"),
                          borderRadius: BorderRadius.circular(16),
                          items: memberList.map((member) {
                            final isMe = member.user.id == currentUid;
                            return DropdownMenuItem(
                              value: member.user.id,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  UserAvatar(
                                    name: member.user.name,
                                    photoUrl: member.user.photoUrl,
                                    radius: 14,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    isMe
                                        ? "${member.user.name} (you)"
                                        : member.user.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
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
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    "Split type",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        (SplitType.equal, "Equal"),
                        (SplitType.exact, "Exact"),
                        (SplitType.shares, "Shares"),
                      ].map((tab) {
                        final isSelected = selectedSplitType == tab.$1;
                        return Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () {
                              setState(() {
                                selectedSplitType = tab.$1;
                                if (selectedSplitType == SplitType.exact) {
                                  for (final userId in selectedMembers) {
                                    exactAmountControllers.putIfAbsent(
                                      userId,
                                      () => TextEditingController(),
                                    );
                                  }
                                } else if (selectedSplitType ==
                                    SplitType.shares) {
                                  for (final userId in selectedMembers) {
                                    shareControllers.putIfAbsent(
                                      userId,
                                      () => TextEditingController(text: "1"),
                                    );
                                  }
                                }
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? scheme.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (isSelected) ...[
                                    Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: scheme.onPrimary,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    tab.$2,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? scheme.onPrimary
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Split between",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (memberList.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            final allSelected =
                                selectedMembers.length == memberList.length;
                            setState(() {
                              if (allSelected) {
                                selectedMembers.clear();
                                for (final c in exactAmountControllers.values) {
                                  c.dispose();
                                }
                                exactAmountControllers.clear();
                                for (final c in shareControllers.values) {
                                  c.dispose();
                                }
                                shareControllers.clear();
                              } else {
                                for (final member in memberList) {
                                  final uid = member.user.id;
                                  selectedMembers.add(uid);
                                  if (selectedSplitType == SplitType.exact) {
                                    exactAmountControllers.putIfAbsent(
                                      uid,
                                      () => TextEditingController(),
                                    );
                                  } else if (selectedSplitType ==
                                      SplitType.shares) {
                                    shareControllers.putIfAbsent(
                                      uid,
                                      () => TextEditingController(text: "1"),
                                    );
                                  }
                                }
                              }
                            });
                          },
                          child: Text(
                            selectedMembers.length == memberList.length
                                ? "Deselect all"
                                : "Select all",
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Column(
                    children: [
                      for (var i = 0; i < memberList.length; i++) ...[
                        Builder(
                          builder: (context) {
                            final member = memberList[i];
                            final userId = member.user.id;
                            final isSelected = selectedMembers.contains(userId);
                            final isMe = userId == currentUid;

                            String previewText = "";
                            if (isSelected && enteredAmount > 0) {
                              if (selectedSplitType == SplitType.equal) {
                                previewText = perPersonEqual % 1 == 0
                                    ? "₹${perPersonEqual.toStringAsFixed(0)}"
                                    : "₹${perPersonEqual.toStringAsFixed(2)}";
                              } else if (selectedSplitType == SplitType.shares) {
                                final s = getMemberShareAmount(userId, enteredAmount);
                                previewText = s % 1 == 0
                                    ? "₹${s.toStringAsFixed(0)}"
                                    : "₹${s.toStringAsFixed(2)}";
                              }
                            }

                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                setState(() {
                                  if (!isSelected) {
                                    selectedMembers.add(userId);
                                    if (selectedSplitType == SplitType.exact) {
                                      exactAmountControllers.putIfAbsent(
                                        userId,
                                        () => TextEditingController(),
                                      );
                                    } else if (selectedSplitType ==
                                        SplitType.shares) {
                                      shareControllers.putIfAbsent(
                                        userId,
                                        () => TextEditingController(text: "1"),
                                      );
                                    }
                                  } else {
                                    selectedMembers.remove(userId);
                                    exactAmountControllers[userId]?.dispose();
                                    exactAmountControllers.remove(userId);
                                    shareControllers[userId]?.dispose();
                                    shareControllers.remove(userId);
                                  }
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
                                  horizontal: 2,
                                ),
                                child: Row(
                                  children: [
                                    UserAvatar(
                                      name: member.user.name,
                                      photoUrl: member.user.photoUrl,
                                      radius: 18,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        isMe
                                            ? "${member.user.name} (you)"
                                            : member.user.name,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    if (previewText.isNotEmpty) ...[
                                      Text(
                                        previewText,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                    ],
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected
                                            ? scheme.primary
                                            : Colors.transparent,
                                        border: Border.all(
                                          color: isSelected
                                              ? scheme.primary
                                              : scheme.outline,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: isSelected
                                          ? Icon(
                                              Icons.check_rounded,
                                              size: 15,
                                              color: scheme.onPrimary,
                                            )
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        if (i < memberList.length - 1)
                          const Divider(height: 1, indent: 48),
                      ],
                    ],
                  ),
                  const SizedBox(height: 15),

                  // ===================================================
                  // EXACT SPLIT INPUTS
                  // ===================================================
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
                          (member) => selectedMembers.contains(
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
                            labelText: "${member.user.name}'s amount",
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

                  // ===================================================
                  // SHARES SPLIT INPUTS
                  // ===================================================
                  if (selectedSplitType == SplitType.shares &&
                      selectedMembers.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Text(
                      "Enter shares for each person",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...memberList
                        .where(
                          (member) => selectedMembers.contains(
                            member.user.id,
                          ),
                        )
                        .map((member) {
                      final controller =
                          shareControllers[member.user.id]!;

                      final calculatedShare = enteredAmount > 0
                          ? getMemberShareAmount(
                              member.user.id,
                              enteredAmount,
                            )
                          : 0.0;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest
                              .withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    member.user.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  if (enteredAmount > 0)
                                    Text(
                                      "Pays: ₹${calculatedShare.toStringAsFixed(2)}",
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  iconSize: 22,
                                  onPressed: () {
                                    final currentVal = double.tryParse(
                                            controller.text.trim()) ??
                                        1;
                                    if (currentVal > 1) {
                                      controller.text =
                                          (currentVal - 1).toInt().toString();
                                      setState(() {});
                                    }
                                  },
                                ),
                                SizedBox(
                                  width: 48,
                                  child: TextField(
                                    controller: controller,
                                    textAlign: TextAlign.center,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: false,
                                    ),
                                    onChanged: (_) {
                                      setState(() {});
                                    },
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      contentPadding:
                                          EdgeInsets.symmetric(vertical: 8),
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  iconSize: 22,
                                  onPressed: () {
                                    final currentVal = double.tryParse(
                                            controller.text.trim()) ??
                                        1;
                                    controller.text =
                                        (currentVal + 1).toInt().toString();
                                    setState(() {});
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 4),
                    Text(
                      "Total: ${totalShares.toInt()} shares"
                      "${enteredAmount > 0 ? " · ₹${enteredAmount.toStringAsFixed(2)}" : ""}",
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: const StadiumBorder(),
                        backgroundColor: scheme.primary,
                        foregroundColor: scheme.onPrimary,
                      ),
                      onPressed: loading ? null : createExpense,
                      child: loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : const Text(
                              "Create Expense",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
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

    for (final controller in exactAmountControllers.values) {
      controller.dispose();
    }

    for (final controller in shareControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }
}
