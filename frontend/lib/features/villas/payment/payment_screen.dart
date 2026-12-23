import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/theme_reveal_host.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../models/payment_args.dart';
import '../../../providers/active_villa_provider.dart';
import '../../../providers/app_config_provider.dart';
import '../../../providers/current_user_provider.dart';
import '../../../providers/payment_action_provider.dart';
import '../../../providers/payment_repository_provider.dart';
import '../../../providers/personal_ledger_provider.dart';
import '../../../providers/refresh_provider.dart';
import '../../../providers/villa_members_provider.dart';
import '../../../services/api_client.dart';
import '../../../services/local_cache_service.dart';
import 'widgets/payment_transfer_visual.dart';

enum _PaymentPhase { edit, saving, error, done }

class PaymentScreen extends ConsumerStatefulWidget {
  final PaymentArgs? args;
  final String? routeVillaId;
  final String? routeOtherUserId;
  final String? routeUserName;

  const PaymentScreen({super.key, required PaymentArgs this.args})
      : routeVillaId = null,
        routeOtherUserId = null,
        routeUserName = null;

  const PaymentScreen.fromRoute({
    super.key,
    required String villaId,
    required String otherUserId,
    String userName = 'Member',
  }) : args = null,
       routeVillaId = villaId,
       routeOtherUserId = otherUserId,
       routeUserName = userName;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  static final RegExp _moneyPattern = RegExp(r'^\d{1,8}(\.\d{0,2})?$');

  late final TextEditingController amountController;
  final FocusNode _amountFocusNode = FocusNode();

  final LocalCacheService _localCache = LocalCacheService();

  _PaymentPhase _phase = _PaymentPhase.edit;
  bool _initializedAmount = false;
  String? _pendingIdempotencyKey;
  int? _pendingAmountPaise;
  String? _errorFeedback;
  double? _reconciledDueOverride;
  double _submittedAmount = 0;
  double _balanceBeforeSubmit = 0;
  double _authoritativeRemainingAfter = 0;

  @override
  void initState() {
    super.initState();

    final initial = widget.args?.remainingAmount;
    _initializedAmount = initial != null;
    amountController = TextEditingController(
      text: initial != null ? initial.toStringAsFixed(2) : '',
    );
    _restoring = _restoreUncertainPaymentIfAny();
  }

  late final Future<void> _restoring;

  Future<void> _restoreUncertainPaymentIfAny() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;
    final villaId = widget.args?.villaId ?? widget.routeVillaId ?? '';
    final otherUserId = widget.args?.userId ?? widget.routeOtherUserId ?? '';
    if (villaId.isEmpty || otherUserId.isEmpty) return;

    final pending = await _localCache.readPendingPayment(
      currentUser.uid,
      villaId: villaId,
      toUserId: otherUserId,
    );
    if (!mounted || pending == null || FirebaseAuth.instance.currentUser?.uid != currentUser.uid) return;
    final startedMs = await _localCache.paymentAttemptTime(
      currentUser.uid,
      pending.key,
    );
    final isExpired =
        startedMs > 0 &&
        DateTime.now().millisecondsSinceEpoch - startedMs >=
            const Duration(hours: 24).inMilliseconds;

    try {
      final recorded = await ref
          .read(paymentRepositoryProvider)
          .checkPaymentRecorded(
            villaId: villaId,
            idempotencyKey: pending.key,
          );
      if (!mounted) return;
      if (recorded) {
        await _localCache.clearPendingPayment(currentUser.uid, key: pending.key);
        if (!mounted) return;
        ref.read(appRefreshProvider).afterPaymentCreated(
              villaId: villaId,
              fromUserId: currentUser.uid,
              toUserId: otherUserId,
            );
        setState(() {
          _submittedAmount = pending.amountPaise / 100.0;
          _phase = _PaymentPhase.done;
        });
        await _refreshAuthoritativeDue(
          villaId: villaId,
          currentUserId: currentUser.uid,
          otherUserId: otherUserId,
          userName: widget.args?.userName ?? widget.routeUserName ?? 'Member',
        );
        return;
      }

      if (isExpired) {
        await _localCache.clearPendingPayment(currentUser.uid, key: pending.key);
        if (!mounted) return;
        ref.read(appRefreshProvider).afterPaymentCreated(
              villaId: villaId,
              fromUserId: currentUser.uid,
              toUserId: otherUserId,
            );
        setState(() {
          _pendingIdempotencyKey = null;
          _pendingAmountPaise = null;
          _phase = _PaymentPhase.error;
          _errorFeedback =
              'Previous payment attempt is over 24 hours old and could not be confirmed. Please check your payment history before paying again.';
        });
        await _refreshAuthoritativeDue(
          villaId: villaId,
          currentUserId: currentUser.uid,
          otherUserId: otherUserId,
          userName: widget.args?.userName ?? widget.routeUserName ?? 'Member',
        );
        return;
      }

      // A missing status can also mean the original request is still in flight.
      setState(() {
        _pendingIdempotencyKey = pending.key;
        _pendingAmountPaise = pending.amountPaise;
        _submittedAmount = pending.amountPaise / 100.0;
        amountController.text = (pending.amountPaise / 100.0).toStringAsFixed(2);
        _phase = _PaymentPhase.error;
        _errorFeedback =
            'Your previous payment is unconfirmed. Tap Pay again to retry safely.';
      });
    } catch (_) {
      // Leave pending recovery record intact for next online check.
      if (!mounted) return;
      setState(() {
        _pendingIdempotencyKey = pending.key;
        _pendingAmountPaise = pending.amountPaise;
      });
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    _amountFocusNode.dispose();
    super.dispose();
  }

  int _toPaise(double value) => (value * 100).round();

  int? _parseInputPaise(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || !_moneyPattern.hasMatch(trimmed)) return null;
    final parts = trimmed.split('.');
    final rupees = int.tryParse(parts[0]) ?? 0;
    final decStr = (parts.length > 1 ? parts[1] : '').padRight(2, '0');
    final paise = int.tryParse(decStr) ?? 0;
    return rupees * 100 + paise;
  }

  String? _resolveMemberPhotoUrl(String villaId, String userId) {
    final members =
        ref.watch(villaMembersByVillaIdProvider(villaId)).asData?.value;
    if (members != null) {
      for (final m in members) {
        if (m.user.id == userId) {
          return m.user.photoUrl;
        }
      }
    }
    return ref.watch(userByIdProvider(userId)).asData?.value?.photoUrl;
  }

  @override
  Widget build(BuildContext context) {
    final directArgs = widget.args;
    if (directArgs != null) {
      return _buildWithArgs(context, directArgs);
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in again.')),
      );
    }

    final ledgerAsync = ref.watch(
      personalLedgerProvider(
        PersonLedgerArgs(
          villaId: widget.routeVillaId ?? '',
          currentUserId: currentUser.uid,
          otherUserId: widget.routeOtherUserId ?? '',
          name: widget.routeUserName ?? 'Member',
        ),
      ),
    );

    return ledgerAsync.when(
      loading: () => const Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                ShimmerListCard(height: 110),
                SizedBox(height: 20),
                ShimmerSkeleton(width: double.infinity, height: 72),
              ],
            ),
          ),
        ),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: Text('Pay ${widget.routeUserName ?? 'Member'}')),
        body: Center(child: Text(e.toString())),
      ),
      data: (data) {
        if (data.summary.youOwe <= 0 && _phase != _PaymentPhase.done) {
          return Scaffold(
            appBar: AppBar(title: Text('Pay ${data.name}')),
            body: const Center(child: Text('No remaining due to pay.')),
          );
        }

        if (!_initializedAmount) {
          _initializedAmount = true;
          amountController.text = data.summary.youOwe.toStringAsFixed(2);
        }

        final resolvedArgs = PaymentArgs(
          obligations: data.obligations,
          userId: data.userId,
          userName: data.name,
          remainingAmount: data.summary.youOwe,
          villaId: widget.routeVillaId ?? '',
        );
        return _buildWithArgs(context, resolvedArgs);
      },
    );
  }

  Widget _buildWithArgs(BuildContext context, PaymentArgs args) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUser = FirebaseAuth.instance.currentUser;
    final currentUserProfile = ref.watch(currentUserProvider).asData?.value;
    final isReadOnly =
        ref.watch(appConfigProvider).asData?.value?.readOnlyMode == true;

    // Observe cached live ledger if available without extra DB reads
    final liveLedger = currentUser == null
        ? null
        : ref
            .watch(
              personalLedgerProvider(
                PersonLedgerArgs(
                  villaId: args.villaId,
                  currentUserId: currentUser.uid,
                  otherUserId: args.userId,
                  name: args.userName,
                ),
              ),
            )
            .asData
            ?.value;

    final effectiveDue = _reconciledDueOverride ??
        liveLedger?.summary.youOwe ??
        args.remainingAmount;

    final villaName = ref.watch(activeVillaProvider)?.villa.name ?? '';
    final recipientPhotoUrl = _resolveMemberPhotoUrl(args.villaId, args.userId);
    final payerPhotoUrl = currentUserProfile?.photoUrl;
    final payerName = currentUserProfile?.name ?? 'You';

    final cardColor = isDark ? const Color(0xFF1C2531) : Colors.white;
    final borderColor =
        isDark ? Colors.white.withValues(alpha: 0.11) : const Color(0xFFCBD5E0);
    final muted = isDark ? const Color(0xFFA0AEC0) : const Color(0xFF576881);
    final mint = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF087871);
    final ctaBg = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF38B2AC);
    final red = isDark ? const Color(0xFFFC9295) : const Color(0xFFB93645);
    final bgColor = Theme.of(context).scaffoldBackgroundColor;

    final showBackButton =
        _phase == _PaymentPhase.edit || _phase == _PaymentPhase.error;

    return PopScope(
      canPop: _phase == _PaymentPhase.edit || _phase == _PaymentPhase.error,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_phase == _PaymentPhase.done) {
          Navigator.of(context).pop(true);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: showBackButton
              ? IconButton(
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                )
              : null,
          title: Text(villaName),
          actions: const [
            ThemeToggleButton(),
            SizedBox(width: 4),
          ],
        ),
        body: (_phase == _PaymentPhase.saving || _phase == _PaymentPhase.done)
            ? _buildReceiptStage(
                context: context,
                args: args,
                payerName: payerName,
                payerPhotoUrl: payerPhotoUrl,
                recipientPhotoUrl: recipientPhotoUrl,
                cardColor: cardColor,
                borderColor: borderColor,
                muted: muted,
                mint: mint,
                ctaBg: ctaBg,
              )
            : _buildFormStage(
                context: context,
                args: args,
                effectiveDue: effectiveDue,
                recipientPhotoUrl: recipientPhotoUrl,
                isReadOnly: isReadOnly,
                isDark: isDark,
                bgColor: bgColor,
                cardColor: cardColor,
                borderColor: borderColor,
                muted: muted,
                mint: mint,
                ctaBg: ctaBg,
                red: red,
              ),
      ),
    );
  }

  Widget _buildFormStage({
    required BuildContext context,
    required PaymentArgs args,
    required double effectiveDue,
    required String? recipientPhotoUrl,
    required bool isReadOnly,
    required bool isDark,
    required Color bgColor,
    required Color cardColor,
    required Color borderColor,
    required Color muted,
    required Color mint,
    required Color ctaBg,
    required Color red,
  }) {
    final duePaise = _toPaise(effectiveDue);
    final parsedPaise = _parseInputPaise(amountController.text);
    final amtPaise = parsedPaise ?? 0;
    final isValid = duePaise > 0 && amtPaise > 0 && amtPaise <= duePaise;
    final remainingPaise = isValid ? duePaise - amtPaise : 0;
    final halfPaise = duePaise ~/ 2;
    final progress =
        isValid && duePaise > 0 ? (amtPaise / duePaise).clamp(0.0, 1.0) : 0.0;

    final isFullSelected = isValid && amtPaise == duePaise;
    final isHalfSelected = isValid && duePaise >= 2 && amtPaise == halfPaise;
    final roseTint = const Color(0xFFFC8181);

    final String statusText;
    final bool statusIsError;
    if (_phase == _PaymentPhase.error && _errorFeedback != null) {
      statusText = _errorFeedback!;
      statusIsError = true;
    } else if (isReadOnly) {
      statusText = 'Payments are paused during maintenance.';
      statusIsError = true;
    } else if (duePaise <= 0) {
      statusText = 'No remaining due to pay.';
      statusIsError = true;
    } else if (isValid) {
      statusText = 'This records a payment you already made.';
      statusIsError = false;
    } else if (amtPaise > duePaise) {
      statusText = 'Enter up to ${formatPaymentRupees(duePaise / 100)}.';
      statusIsError = true;
    } else {
      statusText = 'Enter an amount above ₹0 with up to two decimals.';
      statusIsError = true;
    }

    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          20,
          6,
          20,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Record payment',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.9,
              ),
            ),
            const SizedBox(height: 18),

            // Recipient hero card with subtle rose wave
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                color: bgColor,
                border: Border.all(
                  color: Color.lerp(borderColor, roseTint, 0.36)!,
                ),
                gradient: RadialGradient(
                  center: const Alignment(0, 1.05),
                  radius: 1.15,
                  colors: [
                    roseTint.withValues(alpha: isDark ? 0.16 : 0.13),
                    bgColor,
                  ],
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: -14,
                    height: 112,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: isDark ? 0.36 : 0.28,
                        child: ColorFiltered(
                          colorFilter: ColorFilter.mode(
                            roseTint,
                            BlendMode.srcATop,
                          ),
                          child: Image.asset(
                            'assets/sheets/silk.webp',
                            fit: BoxFit.cover,
                            alignment: Alignment.bottomCenter,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    child: Center(
                      child: Column(
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(1.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: borderColor),
                                ),
                                child: UserAvatar(
                                  name: args.userName,
                                  photoUrl: recipientPhotoUrl,
                                  radius: 16,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  args.userName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            formatPaymentRupees(duePaise / 100),
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1.3,
                              height: 1.22,
                              color: red,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Remaining due',
                            style: TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Text(
              'PAYMENT AMOUNT',
              style: TextStyle(
                fontSize: 11.5,
                letterSpacing: 1.75,
                fontWeight: FontWeight.w600,
                color: muted,
              ),
            ),
            const SizedBox(height: 10),

            // Amount input box
            AnimatedBuilder(
              animation: _amountFocusNode,
              builder: (context, _) {
                final hasFocus = _amountFocusNode.hasFocus;
                return Container(
                  height: 72,
                  padding: const EdgeInsets.fromLTRB(18, 0, 10, 0),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: hasFocus ? mint : borderColor,
                      width: hasFocus ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '₹',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w600,
                          color: mint,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: amountController,
                          focusNode: _amountFocusNode,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.done,
                          scrollPadding: const EdgeInsets.only(bottom: 180),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d{0,8}(\.\d{0,2})?$'),
                            ),
                          ],
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onTap: () {
                            amountController.selection = TextSelection(
                              baseOffset: 0,
                              extentOffset: amountController.text.length,
                            );
                          },
                          onChanged: (_) {
                            final editedPaise =
                                _parseInputPaise(amountController.text);
                            if (_pendingIdempotencyKey != null &&
                                _pendingAmountPaise != null &&
                                editedPaise != _pendingAmountPaise) {
                              _pendingIdempotencyKey = null;
                              _pendingAmountPaise = null;
                            }
                            setState(() {
                              if (_phase == _PaymentPhase.error) {
                                _phase = _PaymentPhase.edit;
                                _errorFeedback = null;
                              }
                            });
                          },
                          onSubmitted: (_) {
                            if (isValid && !isReadOnly) {
                              _submitPayment(
                                args: args,
                                liveDue: effectiveDue,
                              );
                            }
                          },
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit amount',
                        color: muted,
                        icon: const Icon(Icons.edit_outlined, size: 21),
                        onPressed: () {
                          _amountFocusNode.requestFocus();
                          amountController.selection = TextSelection(
                            baseOffset: 0,
                            extentOffset: amountController.text.length,
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            // Full & Half presets
            Row(
              children: [
                Expanded(
                  child: _PresetChipButton(
                    label: 'Full',
                    selected: isFullSelected,
                    enabled: duePaise > 0,
                    mint: mint,
                    borderColor: borderColor,
                    onTap: () {
                      setState(() {
                        _phase = _PaymentPhase.edit;
                        _errorFeedback = null;
                        amountController.text =
                            (duePaise / 100).toStringAsFixed(2);
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PresetChipButton(
                    label: 'Half',
                    selected: isHalfSelected,
                    enabled: duePaise >= 2,
                    mint: mint,
                    borderColor: borderColor,
                    onTap: () {
                      setState(() {
                        _phase = _PaymentPhase.edit;
                        _errorFeedback = null;
                        amountController.text =
                            (halfPaise / 100).toStringAsFixed(2);
                      });
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Summary + progress meter
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Recording now',
                        style: TextStyle(fontSize: 14.5, color: muted),
                      ),
                      Text(
                        isValid ? formatPaymentRupees(amtPaise / 100) : '—',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Remaining after',
                        style: TextStyle(fontSize: 14.5, color: muted),
                      ),
                      Text(
                        isValid
                            ? formatPaymentRupees(remainingPaise / 100)
                            : '—',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: isValid ? mint : null,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      height: 6,
                      width: double.infinity,
                      color: borderColor,
                      alignment: Alignment.centerLeft,
                      child: AnimatedFractionallySizedBox(
                        duration: disableAnim
                            ? Duration.zero
                            : const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        widthFactor: progress,
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: mint,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 17),

            Semantics(
              liveRegion: true,
              child: Center(
                child: Text(
                  statusText,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: statusIsError ? red : muted,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 17),

            SizedBox(
              width: double.infinity,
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
                onPressed: (!isValid || isReadOnly)
                    ? null
                    : () => _submitPayment(
                          args: args,
                          liveDue: effectiveDue,
                        ),
                icon: Icon(
                  _phase == _PaymentPhase.error
                      ? Icons.refresh_rounded
                      : Icons.check_rounded,
                  size: 20,
                ),
                label: Text(
                  _phase == _PaymentPhase.error
                      ? 'Try again'
                      : 'Confirm payment',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptStage({
    required BuildContext context,
    required PaymentArgs args,
    required String payerName,
    required String? payerPhotoUrl,
    required String? recipientPhotoUrl,
    required Color cardColor,
    required Color borderColor,
    required Color muted,
    required Color mint,
    required Color ctaBg,
  }) {
    final isDone = _phase == _PaymentPhase.done;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final isFullSettlement = _toPaise(_authoritativeRemainingAfter) <= 0;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        children: [
          const SizedBox(height: 36),
          PaymentRouteHeader(
            payerName: payerName,
            payerPhotoUrl: payerPhotoUrl,
            recipientName: args.userName,
            recipientPhotoUrl: recipientPhotoUrl,
            isSaving: _phase == _PaymentPhase.saving,
            isDone: isDone,
          ),
          const SizedBox(height: 46),
          PaymentStatusOrb(isDone: isDone),
          const SizedBox(height: 36),
          Semantics(
            liveRegion: true,
            child: Column(
              children: [
                Text(
                  isDone
                      ? 'Payment recorded'
                      : (disableAnim
                          ? 'Recording payment (saving to ledger)…'
                          : 'Recording payment…'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  formatPaymentRupees(_submittedAmount),
                  style: const TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.3,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isDone
                      ? (isFullSettlement
                          ? 'You’re all settled with ${args.userName}.'
                          : 'Partial payment to ${args.userName}')
                      : 'Saving your payment to the ledger.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14.5, color: muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isDone ? 'Previous balance' : 'Current balance',
                      style: TextStyle(fontSize: 14.5, color: muted),
                    ),
                    Text(
                      formatPaymentRupees(_balanceBeforeSubmit),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isDone ? 'Remaining due' : 'Expected balance',
                      style: TextStyle(fontSize: 14.5, color: muted),
                    ),
                    Text(
                      formatPaymentRupees(
                        isDone
                            ? _authoritativeRemainingAfter
                            : (_balanceBeforeSubmit - _submittedAmount)
                                .clamp(0, double.infinity),
                      ),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: mint,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (isDone) ...[
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ctaBg,
                  foregroundColor: const Color(0xFF092724),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Done'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _submitPayment({
    required PaymentArgs args,
    required double liveDue,
  }) async {
    await _restoring;
    if (!mounted || _phase == _PaymentPhase.saving || _phase == _PaymentPhase.done) {
      return;
    }

    final parsedPaise = _parseInputPaise(amountController.text);
    final duePaise = _toPaise(liveDue);
    if (parsedPaise == null || parsedPaise <= 0 || parsedPaise > duePaise) {
      setState(() {
        _phase = _PaymentPhase.edit;
        _errorFeedback = 'Enter a valid payment amount.';
      });
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      setState(() {
        _phase = _PaymentPhase.error;
        _errorFeedback = 'Please log in again.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    final amountValue = parsedPaise / 100.0;
    if (_pendingAmountPaise != null && _pendingAmountPaise != parsedPaise) {
      _pendingIdempotencyKey = null;
    }
    _pendingIdempotencyKey ??= const Uuid().v4();
    _pendingAmountPaise = parsedPaise;
    final operationKey = _pendingIdempotencyKey!;
    setState(() {
      _phase = _PaymentPhase.saving;
      _errorFeedback = null;
      _submittedAmount = amountValue;
      _balanceBeforeSubmit = liveDue;
    });

    try {
      await _localCache.savePendingPayment(
        currentUser.uid,
        key: operationKey,
        villaId: args.villaId,
        toUserId: args.userId,
        amountPaise: parsedPaise,
      );
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != currentUser.uid) return;
      await ref.read(paymentActionProvider).makePayment(
            villaId: args.villaId,
            obligations: args.obligations,
            fromUserId: currentUser.uid,
            toUserId: args.userId,
            amount: amountValue,
            idempotencyKey: _pendingIdempotencyKey,
          );

      _pendingIdempotencyKey = null;
      _pendingAmountPaise = null;
      unawaited(
        _localCache.clearPendingPayment(currentUser.uid, key: operationKey),
      );
      final remainingPaise = (duePaise - parsedPaise).clamp(0, duePaise);
      if (!mounted) return;
      setState(() {
        _authoritativeRemainingAfter = remainingPaise / 100.0;
        _reconciledDueOverride = _authoritativeRemainingAfter;
        _phase = _PaymentPhase.done;
      });
    } on ApiException catch (e, stack) {
      AppLogger.error('Payment failed', e, stack);

      // Reconcile uncertain timeout/network outcomes before offering another try.
      if (e.code == 'SERVER_UNAVAILABLE') {
        final reconciled = await _reconcileAfterUncertainOutcome(
          villaId: args.villaId,
          currentUserId: currentUser.uid,
          otherUserId: args.userId,
          userName: args.userName,
          submittedPaise: parsedPaise,
          idempotencyKey: _pendingIdempotencyKey!,
        );
        if (reconciled || !mounted) return;
        setState(() {
          _phase = _PaymentPhase.error;
          _errorFeedback ??=
              'Couldn’t confirm save due to connection timeout. Trying again is safe.';
        });
        return;
      }

      if (e.code == 'EXCEEDS_DUE' || e.code == 'NO_DUE') {
        _pendingIdempotencyKey = null;
        _pendingAmountPaise = null;
        unawaited(
          _localCache.clearPendingPayment(currentUser.uid, key: operationKey),
        );
        await _refreshAuthoritativeDue(
          villaId: args.villaId,
          currentUserId: currentUser.uid,
          otherUserId: args.userId,
          userName: args.userName,
        );
        if (!mounted) return;
        setState(() {
          _phase = _PaymentPhase.error;
          _errorFeedback = 'Your balance changed. Check the updated due above.';
        });
        return;
      }

      if (e.statusCode == 400 || e.statusCode == 422) {
        _pendingIdempotencyKey = null;
        _pendingAmountPaise = null;
        unawaited(
          _localCache.clearPendingPayment(currentUser.uid, key: operationKey),
        );
      }

      if (!mounted) return;
      setState(() {
        _phase = _PaymentPhase.error;
        _errorFeedback = e.message.isNotEmpty
            ? e.message
            : 'Couldn’t confirm payment. Check your balance before retrying.';
      });
    } catch (e, stack) {
      AppLogger.error('Payment failed', e, stack);
      if (!mounted) return;
      setState(() {
        _phase = _PaymentPhase.error;
        _errorFeedback = 'Couldn’t confirm payment. Check your balance before retrying.';
      });
    }
  }

  Future<bool> _reconcileAfterUncertainOutcome({
    required String villaId,
    required String currentUserId,
    required String otherUserId,
    required String userName,
    required int submittedPaise,
    required String idempotencyKey,
  }) async {
    try {
      // Authoritatively confirm using the exact idempotency key — never infer from balance math.
      final recorded =
          await ref.read(paymentRepositoryProvider).checkPaymentRecorded(
                villaId: villaId,
                idempotencyKey: idempotencyKey,
              );
      if (!mounted) return false;

      final latest =
          await ref.read(personalLedgerRepositoryProvider).getPersonLedger(
                villaId: villaId,
                currentUserId: currentUserId,
                otherUserId: otherUserId,
                name: userName,
              );
      if (!mounted) return false;
      final latestDuePaise = _toPaise(latest.summary.youOwe);

      if (recorded) {
        _pendingIdempotencyKey = null;
        _pendingAmountPaise = null;
        unawaited(
          _localCache.clearPendingPayment(currentUserId, key: idempotencyKey),
        );
        ref.read(appRefreshProvider).afterPaymentCreated(
              villaId: villaId,
              fromUserId: currentUserId,
              toUserId: otherUserId,
            );
        setState(() {
          _authoritativeRemainingAfter = latestDuePaise / 100.0;
          _reconciledDueOverride = _authoritativeRemainingAfter;
          _phase = _PaymentPhase.done;
        });
        return true;
      }

      if (latestDuePaise < submittedPaise) {
        setState(() {
          _reconciledDueOverride = latestDuePaise / 100.0;
          _phase = _PaymentPhase.error;
          _errorFeedback =
              'Your balance changed while offline. Check the updated due above.';
        });
        return false;
      }

      // Not recorded and still payable -> preserve exact idempotency key for safe retry.
      setState(() {
        _reconciledDueOverride = latestDuePaise / 100.0;
        _phase = _PaymentPhase.error;
        _errorFeedback =
            'Payment is unconfirmed. Tap Pay again to retry safely.';
      });
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _refreshAuthoritativeDue({
    required String villaId,
    required String currentUserId,
    required String otherUserId,
    required String userName,
  }) async {
    try {
      final latest = await ref.read(personalLedgerRepositoryProvider).getPersonLedger(
            villaId: villaId,
            currentUserId: currentUserId,
            otherUserId: otherUserId,
            name: userName,
          );
      if (!mounted) return;
      final newDue = latest.summary.youOwe;
      setState(() {
        _reconciledDueOverride = newDue;
        if (newDue > 0) {
          amountController.text = newDue.toStringAsFixed(2);
        }
      });
      ref.invalidate(
        personalLedgerProvider(
          PersonLedgerArgs(
            villaId: villaId,
            currentUserId: currentUserId,
            otherUserId: otherUserId,
            name: userName,
          ),
        ),
      );
    } catch (_) {}
  }
}

class _PresetChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final bool enabled;
  final Color mint;
  final Color borderColor;
  final VoidCallback onTap;

  const _PresetChipButton({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.mint,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Material(
        color: selected ? mint.withValues(alpha: 0.12) : Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? mint : borderColor,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: enabled ? onTap : null,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: !enabled
                    ? Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.35)
                    : (selected ? mint : null),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
