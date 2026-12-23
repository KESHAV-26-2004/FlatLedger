import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/widgets/theme_reveal_host.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../models/villa_member_model.dart';
import '../../../services/api_client.dart';
import '../expenses_history/widgets/expense_ui_helpers.dart';
import 'expense_orb.dart';

enum _Phase {
  ask,
  saving,
  checking,
  saved,
  already,
  lost,
  expired,
  denied,
  limited,
  rejected,
}

/// Shares presentation and retry rules. Callers own the immutable submission,
/// reference and server lookup for the lifetime of one attempt.
class ExpenseMotion extends StatefulWidget {
  const ExpenseMotion({
    super.key,
    required this.title,
    required this.amount,
    required this.submit,
    required this.check,
    required this.onConfirmed,
    required this.onClose,
    required this.started,
    this.resume = false,
    this.revoke = false,
    this.villa = '',
    this.split = '',
    this.participants = const [],
    this.count = 0,
    this.each,
    this.openHistory,
    this.onExpiredReview,
  });
  final String title, villa, split;
  final double amount;
  final double? each;
  final int count;
  final List<VillaMemberModel> participants;
  final bool revoke, resume;
  final DateTime started;
  final Future<void> Function() submit;
  final Future<bool> Function() check;
  final void Function(bool recovered) onConfirmed;
  final VoidCallback onClose;
  final VoidCallback? openHistory, onExpiredReview;

  @override
  State<ExpenseMotion> createState() => _ExpenseMotionState();
}

class _ExpenseMotionState extends State<ExpenseMotion> {
  late _Phase phase;
  String? rejection;
  Timer? timer;
  int seconds = 0;
  bool verifiedAbsent = false;
  bool get sheet => widget.revoke;
  bool get done => phase == _Phase.saved || phase == _Phase.already;
  bool get busy => phase == _Phase.saving || phase == _Phase.checking;
  bool get warning => !done && !busy && phase != _Phase.ask;
  bool get expired =>
      DateTime.now().difference(widget.started) >= const Duration(hours: 24);
  bool get dark => Theme.of(context).brightness == Brightness.dark;
  Color get fg => dark ? const Color(0xfff7fafc) : const Color(0xff172330);
  Color get muted => dark ? const Color(0xffadbdce) : const Color(0xff526479);
  Color get teal => dark ? const Color(0xff4fd1c5) : const Color(0xff087870);
  Color get tone =>
      warning
          ? (dark ? const Color(0xffffc471) : const Color(0xffa45b06))
          : sheet && !done
          ? (dark ? const Color(0xffff939a) : const Color(0xffbc3545))
          : teal;

  @override
  void initState() {
    super.initState();
    phase =
        widget.resume
            ? _Phase.checking
            : sheet
            ? _Phase.ask
            : _Phase.saving;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.resume) {
        _check(retry: false);
      } else if (!sheet) {
        _submit();
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _set(_Phase value) {
    if (mounted) setState(() => phase = value);
  }

  void _confirmed({bool recovered = false, bool already = false}) {
    if (!mounted) return;
    _set(already ? _Phase.already : _Phase.saved);
    widget.onConfirmed(recovered);
  }

  Future<void> _submit() async {
    if (expired) {
      _set(_Phase.expired);
      return;
    }
    _set(_Phase.saving);
    try {
      await widget.submit().timeout(const Duration(seconds: 32));
    } catch (e) {
      if (!mounted) return;
      if (!_handle(e)) await _check(retry: false);
      return;
    }
    _confirmed();
  }

  Future<void> _check({required bool retry}) async {
    verifiedAbsent = false;
    _set(_Phase.checking);
    try {
      final recorded = await widget.check().timeout(
        const Duration(seconds: 15),
      );
      if (!mounted) return;
      if (recorded) {
        _confirmed(recovered: true);
        return;
      }
    } catch (e) {
      if (mounted && !_handle(e)) _set(expired ? _Phase.expired : _Phase.lost);
      return;
    }
    verifiedAbsent = true;
    if (expired) {
      _set(_Phase.expired);
      return;
    }
    if (retry) {
      verifiedAbsent = false;
      await _submit();
    } else {
      _set(_Phase.lost);
    }
  }

  bool _handle(Object e) {
    if (e is! ApiException) return false;
    if (sheet && e.code == 'ALREADY_VOIDED') {
      _confirmed(recovered: true, already: true);
    } else if (e.statusCode == 429) {
      final until = e.retryAt ?? DateTime.now().add(const Duration(minutes: 1));
      void tick() {
        seconds =
            (until.difference(DateTime.now()).inMilliseconds / 1000).ceil();
        if (seconds <= 0) timer?.cancel();
        _set(_Phase.limited);
      }

      timer?.cancel();
      timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
      tick();
    } else if (e.statusCode == 401 || e.statusCode == 403) {
      rejection = e.message;
      _set(_Phase.denied);
    } else if (e.statusCode >= 400 &&
            e.statusCode < 500 &&
            e.statusCode != 408 ||
        e.code == 'MAINTENANCE_READ_ONLY') {
      rejection = e.message;
      _set(_Phase.rejected);
    } else {
      return false;
    }
    return true;
  }

  (String, String, IconData) get message {
    final noun = sheet ? 'revocation' : 'expense';
    final each = widget.each;
    final effect =
        each == null
            ? 'This reverses each person’s share.'
            : 'This removes ${widget.count == 2 ? "both" : widget.count} ${formatExpenseAmount(each)} shares from balances.';
    return switch (phase) {
      _Phase.ask => (
        'Revoke expense?',
        '$effect The expense stays in history.',
        Icons.undo_rounded,
      ),
      _Phase.saving =>
        sheet
            ? (
              'Revoking expense…',
              'Updating shared balances.',
              Icons.undo_rounded,
            )
            : (
              'Adding expense…',
              'Saving ${widget.title} to your villa’s ledger.',
              Icons.receipt_long_outlined,
            ),
      _Phase.checking => (
        'Checking status…',
        sheet
            ? 'Checking whether this expense was revoked.'
            : 'Looking up your original expense.',
        Icons.search_rounded,
      ),
      _Phase.saved =>
        sheet
            ? (
              'Expense revoked',
              'Balances are updated. The expense stays in history.',
              Icons.check,
            )
            : (
              'Expense added',
              '${widget.title} is now in your villa’s ledger.',
              Icons.check,
            ),
      _Phase.already => (
        'Already revoked',
        'This expense was revoked earlier. Balances haven’t changed again.',
        Icons.check,
      ),
      _Phase.lost => (
        'Couldn’t confirm $noun',
        sheet
            ? 'Try again to check whether this expense was revoked.'
            : 'Try again to check whether this expense was saved.',
        Icons.wifi_off_rounded,
      ),
      _Phase.expired => (
        sheet ? 'Check expense details' : 'Check your history',
        'This request is over 24 hours old. Review it before taking further action.',
        Icons.schedule,
      ),
      _Phase.denied => (
        'Access changed',
        rejection!,
        Icons.lock_outline_rounded,
      ),
      _Phase.limited => (
        'Please wait',
        'Too many requests. Check again shortly.',
        Icons.schedule,
      ),
      _Phase.rejected => (
        sheet ? 'Unable to revoke' : 'Unable to add expense',
        rejection!,
        Icons.info_outline_rounded,
      ),
    };
  }

  Widget _button(
    String label,
    VoidCallback? action, {
    bool secondary = false,
    bool retry = false,
  }) {
    final red = sheet && !done;
    final bg =
        secondary
            ? (sheet ? muted.withValues(alpha: .13) : Colors.transparent)
            : red
            ? const Color(0xffff979e)
            : const Color(0xff4fd1c5);
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        style: TextButton.styleFrom(
          backgroundColor: bg,
          foregroundColor:
              secondary
                  ? (sheet ? fg : teal)
                  : red
                  ? const Color(0xff471217)
                  : const Color(0xff072d2b),
          disabledForegroundColor: const Color(0xff471217),
          shape: const StadiumBorder(),
          minimumSize: Size(
            0,
            sheet
                ? (done ? 51 : 48)
                : secondary
                ? 48
                : 54,
          ),
          textStyle: TextStyle(
            fontSize: sheet ? 15 : 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        onPressed: action,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (retry) ...[
              const Icon(Icons.refresh_rounded, size: 19),
              const SizedBox(width: 7),
            ],
            Flexible(child: Text(label, textAlign: TextAlign.center)),
          ],
        ),
      ),
    );
  }

  Widget _actions() {
    final close = widget.onClose;
    final review = sheet ? 'View expense details' : 'Check history';
    final view = sheet ? close : widget.openHistory;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: sheet ? 104 : 113),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (busy) ...[
            _PulseDots(tone),
            const SizedBox(height: 16),
            Text(
              phase == _Phase.checking
                  ? 'Checking the ledger…'
                  : 'Waiting for confirmation…',
              style: TextStyle(color: muted, fontSize: 14),
            ),
          ] else if (phase == _Phase.ask) ...[
            _button('Revoke expense', () {
              if (!busy) _submit();
            }),
            const SizedBox(height: 8),
            _button('Cancel', close, secondary: true),
          ] else if (phase == _Phase.lost || phase == _Phase.limited) ...[
            _button(
              seconds > 0 ? 'Try again in ${seconds}s' : 'Try again',
              seconds > 0
                  ? null
                  : () {
                    if (!busy) _check(retry: true);
                  },
              retry: seconds <= 0,
            ),
            const SizedBox(height: 8),
            _button(review, view, secondary: true),
          ] else if (phase == _Phase.expired)
            _button(review, () {
              if (verifiedAbsent) widget.onExpiredReview?.call();
              view?.call();
            })
          else
            _button(done || sheet ? 'Done' : 'Back to expense', close),
        ],
      ),
    );
  }

  Widget _status() {
    final (title, copy, icon) = message;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height:
              sheet
                  ? 98
                  : MediaQuery.sizeOf(context).height < 755
                  ? 167
                  : 212,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ExpenseOrb(
              sheet: sheet,
              busy: busy,
              done: done,
              warning: warning,
              tone: tone,
              icon: icon,
            ),
          ),
        ),
        SizedBox(height: sheet ? 3 : 12),
        TweenAnimationBuilder<double>(
          key: ValueKey(phase),
          tween: Tween(
            begin: MediaQuery.disableAnimationsOf(context) ? 1.0 : .25,
            end: 1,
          ),
          duration: const Duration(milliseconds: 210),
          curve: Curves.easeOut,
          builder:
              (_, v, child) => Opacity(
                opacity: v,
                child: Transform.translate(
                  offset: Offset(0, 4 * (1 - v)),
                  child: child,
                ),
              ),
          child: Semantics(
            liveRegion: true,
            child: Column(
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: fg,
                    fontSize:
                        sheet
                            ? (MediaQuery.sizeOf(context).width < 360 ? 19 : 22)
                            : 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: sheet ? -.7 : -.95,
                    height: 1.17,
                  ),
                ),
                SizedBox(height: sheet ? 6 : 9),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: sheet ? 325 : 310,
                    minHeight: sheet ? 40 : 44,
                  ),
                  child: Text(
                    copy,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: muted,
                      fontSize: sheet ? 14 : 15,
                      height: sheet ? 20 / 14 : 1.48,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _summary() {
    final style = TextStyle(
      color: fg,
      fontSize: sheet ? 14 : 16,
      fontWeight: FontWeight.w600,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          sheet
              ? Icons.receipt_long_outlined
              : resolveExpenseVisualFromText(widget.title).icon,
          size: sheet ? 17 : 21,
          color: sheet ? tone : teal,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        if (sheet) ...[
          Text(' · ', style: style),
          Flexible(
            child: Text(
              formatExpenseAmount(widget.amount),
              style: style.copyWith(color: tone),
            ),
          ),
        ],
      ],
    );
  }

  Widget _ticket() {
    final card = dark ? const Color(0xff1c2531) : Colors.white;
    final each = widget.each;
    final people = widget.participants;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: dark ? const Color(0x20ffffff) : const Color(0xffd8e2ea),
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(card, tone, .07)!, card],
          stops: const [0, .52],
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 19, 18, 16),
            child: Column(
              children: [
                _summary(),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatExpenseAmount(widget.amount),
                    style: TextStyle(
                      color: fg,
                      fontSize: 44,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -1.8,
                      height: 60 / 44,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 1,
            child: CustomPaint(painter: _Perforation(muted, background)),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.split,
                        style: TextStyle(
                          color: fg,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(
                          text:
                              widget.count == 1
                                  ? '1 person'
                                  : '${widget.count} people',
                          children: [
                            if (each != null)
                              TextSpan(
                                text: '  ·  ${formatExpenseAmount(each)} each',
                                style: TextStyle(
                                  color: teal,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                        style: TextStyle(color: muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (people.isNotEmpty)
                  SizedBox(
                    width: 32 + 23.0 * (people.length.clamp(1, 4) - 1),
                    height: 32,
                    child: Stack(
                      children: [
                        for (final (i, m) in people.take(4).indexed)
                          Positioned(
                            left: i * 23.0,
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: card,
                              child:
                                  i == 3 && people.length > 4
                                      ? Text(
                                        '+${people.length - 3}',
                                        style: TextStyle(
                                          color: teal,
                                          fontSize: 12,
                                        ),
                                      )
                                      : UserAvatar(
                                        name: m.user.name,
                                        photoUrl: m.user.photoUrl,
                                        radius: 14,
                                      ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color get background =>
      dark ? const Color(0xff0f1419) : const Color(0xfff6f9fb);
  Widget _full() => Scaffold(
    backgroundColor: background,
    appBar: AppBar(
      backgroundColor: background,
      automaticallyImplyLeading: false,
      centerTitle: true,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.home_outlined, size: 19, color: muted),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              widget.villa,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17,
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      actions: const [ThemeToggleButton(), SizedBox(width: 4)],
    ),
    body: SafeArea(
      child: LayoutBuilder(
        builder:
            (context, box) => SingleChildScrollView(
              child: Container(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                padding: const EdgeInsets.fromLTRB(21, 14, 21, 10),
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -.56),
                    radius: .51,
                    colors: [
                      tone.withValues(alpha: .18),
                      tone.withValues(alpha: 0),
                    ],
                  ),
                ),
                child: IntrinsicHeight(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Spacer(),
                      _status(),
                      SizedBox(height: box.maxHeight < 680 ? 16 : 28),
                      _ticket(),
                      const SizedBox(height: 18),
                      const Spacer(),
                      _actions(),
                    ],
                  ),
                ),
              ),
            ),
      ),
    ),
  );

  Color get _panelSurface => dark ? const Color(0xff151f29) : Colors.white;

  Widget _panel() => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(11, 12, 11, 12),
    child: Container(
      constraints: const BoxConstraints(maxWidth: 578),
      decoration: BoxDecoration(
        color: _panelSurface,
        borderRadius: BorderRadius.circular(34),
        border: Border.all(
          color: dark ? const Color(0x20ffffff) : const Color(0xffd8e2ea),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.56 : 0.18),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -.67),
              radius: .52,
              colors: [
                tone.withValues(alpha: .21),
                _panelSurface.withValues(alpha: 0),
              ],
            ),
          ),
          child: SingleChildScrollView(
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Positioned(
                  top: 8,
                  child: Container(
                    width: 34,
                    height: 4,
                    decoration: BoxDecoration(
                      color: muted.withValues(alpha: .44),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _status(),
                      Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 14),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 24),
                          child: _summary(),
                        ),
                      ),
                      _actions(),
                    ],
                  ),
                ),
                if (!busy && !done)
                  Positioned(
                    right: 7,
                    top: 7,
                    child: IconButton(
                      tooltip: 'Close',
                      onPressed: widget.onClose,
                      icon: CircleAvatar(
                        radius: 17,
                        backgroundColor: muted.withValues(alpha: .13),
                        child: Icon(Icons.close, size: 18, color: fg),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) =>
      PopScope<Object?>(canPop: !busy, child: sheet ? _panel() : _full());
}

class _Perforation extends CustomPainter {
  _Perforation(this.color, this.bg);
  final Color color, bg;
  @override
  void paint(Canvas c, Size size) {
    final pen = Paint()..color = color.withValues(alpha: .38);
    for (double x = 18; x < size.width - 18; x += 7) {
      c.drawLine(Offset(x, 0), Offset(x + 4, 0), pen);
    }
    pen.color = bg;
    c.drawCircle(Offset.zero, 7, pen);
    c.drawCircle(Offset(size.width, 0), 7, pen);
  }

  @override
  bool shouldRepaint(_Perforation old) => color != old.color || bg != old.bg;
}

class _PulseDots extends StatefulWidget {
  const _PulseDots(this.color);
  final Color color;
  @override
  State<_PulseDots> createState() => _PulseDotsState();
}

class _PulseDotsState extends State<_PulseDots>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder:
        (_, child) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            3,
            (i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Opacity(
                opacity: 1 - .44 * (_controller.value - i * .2).abs(),
                child: CircleAvatar(radius: 3.5, backgroundColor: widget.color),
              ),
            ),
          ),
        ),
  );
}
