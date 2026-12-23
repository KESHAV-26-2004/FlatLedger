import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/user_avatar.dart';

/// Special sentinel return value when user confirms an avatar (distinguishes
/// confirming a `null`/default avatar reset from pressing Back/Cancel).
class AvatarPickerSelection {
  final String? photoUrl;
  const AvatarPickerSelection(this.photoUrl);
}

/// Decorative concentric glow rings and sparkles matching the Profile & Avatar
/// Picker references.
class AvatarAuraDecor extends StatelessWidget {
  final double size;
  final Widget child;

  const AvatarAuraDecor({
    super.key,
    required this.size,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final teal = Theme.of(context).colorScheme.primary;
    final outerSize = size + 76;

    return SizedBox(
      width: outerSize,
      height: outerSize - 10,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _AvatarAuraPainter(
                accent: teal,
                isDark: isDark,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _AvatarAuraPainter extends CustomPainter {
  final Color accent;
  final bool isDark;

  const _AvatarAuraPainter({
    required this.accent,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) / 2;

    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: isDark ? 0.16 : 0.14),
          accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: maxR));
    canvas.drawCircle(center, maxR, glowPaint);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final factor in [0.70, 0.85, 1.0]) {
      ringPaint.color = accent.withValues(
        alpha: isDark ? (0.20 * (1.2 - factor)) : (0.22 * (1.2 - factor)),
      );
      canvas.drawCircle(center, maxR * factor * 0.92, ringPaint);
    }

    // Three subtle 4-point sparkles around the portrait.
    _drawSparkle(
      canvas,
      center + Offset(-maxR * 0.84, -maxR * 0.10),
      6.0,
      accent.withValues(alpha: isDark ? 0.72 : 0.85),
    );
    _drawSparkle(
      canvas,
      center + Offset(maxR * 0.72, -maxR * 0.48),
      4.2,
      accent.withValues(alpha: isDark ? 0.65 : 0.78),
    );
    _drawSparkle(
      canvas,
      center + Offset(maxR * 0.82, maxR * 0.24),
      5.2,
      accent.withValues(alpha: isDark ? 0.62 : 0.75),
    );
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - radius)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _AvatarAuraPainter oldDelegate) {
    return oldDelegate.accent != accent || oldDelegate.isDark != isDark;
  }
}

class AvatarPickerScreen extends StatefulWidget {
  final String displayName;
  final String? initialPhotoUrl;

  const AvatarPickerScreen({
    super.key,
    required this.displayName,
    required this.initialPhotoUrl,
  });

  @override
  State<AvatarPickerScreen> createState() => _AvatarPickerScreenState();
}

class _AvatarPickerScreenState extends State<AvatarPickerScreen> {
  static const List<(String, String)> _categories = [
    ('all', 'All'),
    ('campus', 'Campus'),
    ('pals', 'Pals'),
    ('style', 'Style'),
    ('funk', 'Funk'),
    ('duos', 'Duos'),
  ];

  late String? _previewPhotoUrl;
  late String _selectedCollection;
  final TextEditingController _searchController = TextEditingController();
  final math.Random _random = math.Random();
  final Map<String, GlobalKey> _categoryKeys = {
    for (final c in _categories) c.$1: GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    _previewPhotoUrl = widget.initialPhotoUrl;
    final initialSpec = findPresetAvatar(widget.initialPhotoUrl);
    _selectedCollection = initialSpec?.collection ?? 'campus';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _categoryKeys[_selectedCollection]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.4,
          duration: Duration.zero,
        );
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<PresetAvatarSpec> get _visibleAvatars {
    final query = _searchController.text.trim().toLowerCase();
    return kPresetAvatars.where((avatar) {
      final matchesCategory = _selectedCollection == 'all' ||
          avatar.collection == _selectedCollection;
      if (!matchesCategory) return false;
      if (query.isEmpty) return true;
      return avatar.label.toLowerCase().contains(query) ||
          avatar.id.toLowerCase().contains(query);
    }).toList();
  }

  void _shuffleAvatar() {
    final candidates = _visibleAvatars;
    if (candidates.isEmpty) return;
    if (candidates.length == 1) {
      setState(() => _previewPhotoUrl = candidates.first.photoUrlValue);
      return;
    }
    PresetAvatarSpec picked;
    do {
      picked = candidates[_random.nextInt(candidates.length)];
    } while (picked.photoUrlValue == _previewPhotoUrl);
    setState(() => _previewPhotoUrl = picked.photoUrlValue);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentSpec = findPresetAvatar(_previewPhotoUrl);
    final visible = _visibleAvatars;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final isCompact = viewInsets.bottom > 80 || screenHeight < 660;
    final previewDiameter = isCompact ? 62.0 : 100.0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: "Back",
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(null),
        ),
        title: const Text(
          "Choose avatar",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
            ),
            onPressed: () {
              setState(() => _previewPhotoUrl = null);
            },
            child: Text(
              "Reset",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: scheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Pinned Preview + Search + Categories
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  AvatarAuraDecor(
                    size: previewDiameter,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: scheme.primary.withValues(alpha: 0.75),
                          width: 2,
                        ),
                      ),
                      child: UserAvatar(
                        name: widget.displayName,
                        photoUrl: _previewPhotoUrl,
                        radius: (previewDiameter - 6) / 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  AnimatedSwitcher(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 160),
                    child: Text(
                      currentSpec?.label ?? "Default initial",
                      key: ValueKey(currentSpec?.id ?? 'default'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: "Search ${kPresetAvatars.length} avatars",
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    tooltip: "Clear search",
                                    icon: const Icon(Icons.close_rounded, size: 18),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(999),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(999),
                              borderSide: BorderSide(
                                color: isDark
                                    ? const Color(0x1AFFFFFF)
                                    : scheme.outline,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(999),
                              borderSide: BorderSide(
                                color: scheme.primary,
                                width: 1.8,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: Material(
                          color: scheme.surfaceContainerHighest,
                          shape: CircleBorder(
                            side: BorderSide(
                              color: isDark
                                  ? const Color(0x1AFFFFFF)
                                  : scheme.outline,
                            ),
                          ),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: visible.isEmpty ? null : _shuffleAvatar,
                            child: Tooltip(
                              message: "Shuffle visible avatars",
                              child: Icon(
                                Icons.shuffle_rounded,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: _categories.map((cat) {
                  final selected = _selectedCollection == cat.$1;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      key: _categoryKeys[cat.$1],
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        setState(() => _selectedCollection = cat.$1);
                      },
                      child: AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                        constraints: const BoxConstraints(minHeight: 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? scheme.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          cat.$2,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? scheme.onPrimary
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: visible.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          "No avatars match your search.",
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 16,
                        childAspectRatio: 1,
                      ),
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final avatar = visible[index];
                        final isSelected =
                            _previewPhotoUrl == avatar.photoUrlValue;

                        return Semantics(
                          label: avatar.label,
                          selected: isSelected,
                          button: true,
                          child: Tooltip(
                            message: avatar.label,
                            child: InkResponse(
                              radius: 40,
                              onTap: () {
                                setState(() {
                                  _previewPhotoUrl = avatar.photoUrlValue;
                                });
                              },
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final cellSize = math.min(
                                    constraints.maxWidth,
                                    constraints.maxHeight,
                                  );
                                  final imgSize = math.min(69.0, cellSize);
                                  return Center(
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      alignment: Alignment.center,
                                      children: [
                                        AnimatedContainer(
                                          duration: reduceMotion
                                              ? Duration.zero
                                              : const Duration(milliseconds: 160),
                                          width: imgSize,
                                          height: imgSize,
                                          padding: EdgeInsets.all(
                                            isSelected ? 3 : 0,
                                          ),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: isSelected
                                                ? Border.all(
                                                    color: scheme.primary,
                                                    width: 2.2,
                                                  )
                                                : null,
                                          ),
                                          child: UserAvatar(
                                            name: widget.displayName,
                                            photoUrl: avatar.photoUrlValue,
                                            radius: (imgSize -
                                                    (isSelected ? 10.4 : 0)) /
                                                2,
                                          ),
                                        ),
                                        if (isSelected)
                                          Positioned(
                                            right: 0,
                                            bottom: 0,
                                            child: Container(
                                              width: 22,
                                              height: 22,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: scheme.primary,
                                                border: Border.all(
                                                  color: Theme.of(context)
                                                      .scaffoldBackgroundColor,
                                                  width: 2,
                                                ),
                                              ),
                                              child: Icon(
                                                Icons.check_rounded,
                                                size: 13,
                                                color: scheme.onPrimary,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            // Pinned Bottom CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: const StadiumBorder(),
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text(
                    "Use avatar",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop(
                      AvatarPickerSelection(_previewPhotoUrl),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
