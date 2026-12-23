import 'package:flutter/material.dart';

import '../../../../core/utils/date_utils.dart';
import '../../../../models/expense_model.dart';

enum ExpenseTone { mint, gold, sky, violet }

class ExpenseVisualStyle {
  final IconData icon;
  final ExpenseTone tone;

  const ExpenseVisualStyle({
    required this.icon,
    required this.tone,
  });

  Color color(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (tone) {
      case ExpenseTone.mint:
        return isDark ? const Color(0xFF4FD1C5) : const Color(0xFF087871);
      case ExpenseTone.gold:
        return isDark ? const Color(0xFFFFC570) : const Color(0xFFAC5900);
      case ExpenseTone.sky:
        return isDark ? const Color(0xFF85C8FF) : const Color(0xFF196BB4);
      case ExpenseTone.violet:
        return isDark ? const Color(0xFFBCAAFF) : const Color(0xFF7352BD);
    }
  }
}

/// Extracts the raw expense title from an `expenseCreated` activity title
/// formatted by the backend as `"<creatorName> added <title> expense"`.
String extractExpenseTitleFromActivity(
  String activityTitle, {
  String? actorName,
}) {
  var value = activityTitle.trim();
  if (actorName != null && actorName.isNotEmpty) {
    final prefix = '$actorName added ';
    if (value.startsWith(prefix)) {
      value = value.substring(prefix.length);
    }
  } else {
    final addedIdx = value.indexOf(' added ');
    if (addedIdx >= 0) {
      value = value.substring(addedIdx + ' added '.length);
    }
  }
  if (value.endsWith(' expense')) {
    value = value.substring(0, value.length - ' expense'.length);
  }
  return value.trim();
}

ExpenseVisualStyle resolveExpenseVisual(ExpenseModel expense) {
  return resolveExpenseVisualFromText(
    '${expense.title} ${expense.category ?? ''}',
    seed: expense.id,
  );
}

ExpenseVisualStyle resolveExpenseVisualFromText(
  String rawText, {
  String seed = '',
}) {
  final text = rawText.toLowerCase();

  if (RegExp(
    r'\b(paneer|food|lunch|dinner|breakfast|snack|snacks|meal|pizza|biryani|tiffin|cook|roti|dal|rice|egg|eggs|curd|maggi)\b',
  ).hasMatch(text)) {
    return const ExpenseVisualStyle(
      icon: Icons.soup_kitchen_outlined,
      tone: ExpenseTone.gold,
    );
  }
  if (RegExp(
    r'\b(grocer|grocery|groceries|veg|vegetable|vegetables|fruit|market|mart|sabzi|ration|shop)\b',
  ).hasMatch(text)) {
    return const ExpenseVisualStyle(
      icon: Icons.shopping_basket_outlined,
      tone: ExpenseTone.mint,
    );
  }
  if (RegExp(
    r'\b(milk|water|tea|coffee|chai|drink|juice|dairy)\b',
  ).hasMatch(text)) {
    return const ExpenseVisualStyle(
      icon: Icons.local_drink_outlined,
      tone: ExpenseTone.sky,
    );
  }
  if (RegExp(
    r'\b(wifi|wi-fi|internet|broadband|recharge)\b',
  ).hasMatch(text)) {
    return const ExpenseVisualStyle(
      icon: Icons.wifi_rounded,
      tone: ExpenseTone.sky,
    );
  }
  if (RegExp(
    r'\b(electricity|power|gas|cylinder|bill|utilities)\b',
  ).hasMatch(text)) {
    return const ExpenseVisualStyle(
      icon: Icons.bolt_rounded,
      tone: ExpenseTone.gold,
    );
  }
  if (RegExp(
    r'\b(rent|room|flat|villa|deposit|maintenance)\b',
  ).hasMatch(text)) {
    return const ExpenseVisualStyle(
      icon: Icons.home_outlined,
      tone: ExpenseTone.mint,
    );
  }
  if (RegExp(
    r'\b(taxi|cab|uber|ola|auto|petrol|fuel|travel|bus|metro)\b',
  ).hasMatch(text)) {
    return const ExpenseVisualStyle(
      icon: Icons.directions_car_outlined,
      tone: ExpenseTone.violet,
    );
  }
  if (RegExp(
    r'\b(clean|cleaning|laundry|soap|detergent|maid|trash)\b',
  ).hasMatch(text)) {
    return const ExpenseVisualStyle(
      icon: Icons.cleaning_services_outlined,
      tone: ExpenseTone.sky,
    );
  }

  const tones = [
    ExpenseTone.mint,
    ExpenseTone.violet,
    ExpenseTone.sky,
    ExpenseTone.gold,
  ];
  return ExpenseVisualStyle(
    icon: Icons.receipt_long_outlined,
    tone: tones[seed.hashCode.abs() % tones.length],
  );
}

class ExpenseIconBadge extends StatelessWidget {
  final ExpenseVisualStyle style;
  final double size;
  final double iconSize;

  const ExpenseIconBadge({
    super.key,
    required this.style,
    this.size = 42,
    this.iconSize = 21,
  });

  @override
  Widget build(BuildContext context) {
    final tint = style.color(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tint.withValues(alpha: 0.13),
      ),
      alignment: Alignment.center,
      child: Icon(
        style.icon,
        size: iconSize,
        color: tint,
      ),
    );
  }
}

/// Formats an amount with Indian-style comma grouping (e.g. ₹15,000 or ₹250.50).
String formatExpenseAmount(double amount) {
  final isNegative = amount < 0;
  final abs = amount.abs();
  final fixed = abs % 1 == 0 ? abs.toStringAsFixed(0) : abs.toStringAsFixed(2);
  final parts = fixed.split('.');
  final intPart = parts[0];
  final decPart = parts.length > 1 ? '.${parts[1]}' : '';

  String grouped;
  if (intPart.length <= 3) {
    grouped = intPart;
  } else {
    final lastThree = intPart.substring(intPart.length - 3);
    var rest = intPart.substring(0, intPart.length - 3);
    final chunks = <String>[];
    while (rest.length > 2) {
      chunks.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) chunks.insert(0, rest);
    grouped = '${chunks.join(',')},$lastThree';
  }

  return '${isNegative ? '-' : ''}₹$grouped$decPart';
}

const List<String> _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _fullMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String formatExactExpenseDateTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  final month = _shortMonths[local.month - 1];
  return '${local.day} $month ${local.year} · ${AppDateUtils.formatTime(local)}';
}

class ExpenseDateGroup {
  final String label;
  final bool showFullDate;
  final List<ExpenseModel> items;

  const ExpenseDateGroup({
    required this.label,
    required this.showFullDate,
    required this.items,
  });
}

/// Groups expenses locally by calendar date rules without any extra DB reads:
/// 1. Today
/// 2. Yesterday
/// 3. Past 7 days (2..6 calendar days ago, even across month/year boundaries)
/// 4. Earlier this month
/// 5. Month and year (e.g. November 2026)
/// 6. Previous year (e.g. 2025)
List<ExpenseDateGroup> groupExpensesByDate(
  List<ExpenseModel> expenses,
  DateTime now,
) {
  final todayUtc = DateTime.utc(now.year, now.month, now.day);
  final orderedKeys = <String>[];
  final buckets = <String, List<ExpenseModel>>{};
  final showDateFlags = <String, bool>{};

  final sorted = [...expenses]
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  for (final expense in sorted) {
    final local = expense.createdAt.toLocal();
    final dayUtc = DateTime.utc(local.year, local.month, local.day);
    final ageDays = todayUtc.difference(dayUtc).inDays;

    late final String label;
    late final bool showFullDate;

    if (ageDays <= 0) {
      label = 'Today';
      showFullDate = false;
    } else if (ageDays == 1) {
      label = 'Yesterday';
      showFullDate = false;
    } else if (ageDays >= 2 && ageDays <= 6) {
      label = 'Past 7 days';
      showFullDate = true;
    } else if (local.year == now.year && local.month == now.month) {
      label = 'Earlier this month';
      showFullDate = true;
    } else if (local.year == now.year) {
      label = '${_fullMonths[local.month - 1]} ${local.year}';
      showFullDate = true;
    } else {
      label = '${local.year}';
      showFullDate = true;
    }

    if (!buckets.containsKey(label)) {
      orderedKeys.add(label);
      buckets[label] = [];
      showDateFlags[label] = showFullDate;
    }
    buckets[label]!.add(expense);
  }

  return [
    for (final key in orderedKeys)
      ExpenseDateGroup(
        label: key,
        showFullDate: showDateFlags[key] ?? true,
        items: buckets[key]!,
      ),
  ];
}
