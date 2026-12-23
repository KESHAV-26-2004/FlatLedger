import 'package:flutter/material.dart';

class VillaIconSpec {
  final String id;
  final String label;
  final String assetPath;

  const VillaIconSpec({
    required this.id,
    required this.label,
    required this.assetPath,
  });

  String get imageUrlValue => 'preset:$id';
}

const List<VillaIconSpec> kVillaIcons = [
  VillaIconSpec(
    id: 'mint_courtyard',
    label: 'Mint Courtyard',
    assetPath: 'assets/villas/mint_courtyard.webp',
  ),
  VillaIconSpec(
    id: 'casa_bloom',
    label: 'Casa Bloom',
    assetPath: 'assets/villas/casa_bloom.webp',
  ),
  VillaIconSpec(
    id: 'skyline_pool',
    label: 'Skyline Pool',
    assetPath: 'assets/villas/skyline_pool.webp',
  ),
  VillaIconSpec(
    id: 'alpine_hideaway',
    label: 'Alpine Hideaway',
    assetPath: 'assets/villas/alpine_hideaway.webp',
  ),
];

/// Resolves the villa icon index (0..3) from an optional saved `imageUrl`
/// (`preset:<id>`), falling back deterministically to [villaId] hash when null.
int resolveVillaStyleIndex(String villaId, {String? imageUrl}) {
  if (imageUrl != null && imageUrl.startsWith('preset:')) {
    final id = imageUrl.substring('preset:'.length);
    for (var i = 0; i < kVillaIcons.length; i++) {
      if (kVillaIcons[i].id == id) return i;
    }
  }
  if (villaId.isEmpty) return 0;
  var hash = 0;
  for (var i = 0; i < villaId.length; i++) {
    hash = (hash * 31 + villaId.codeUnitAt(i)) & 0x7fffffff;
  }
  return hash % kVillaIcons.length;
}

/// Returns the bundled villa WebP illustration path for [villaId] / [imageUrl].
String villaAssetForId(String villaId, {String? imageUrl}) =>
    kVillaIcons[resolveVillaStyleIndex(villaId, imageUrl: imageUrl)].assetPath;

/// Returns a subtle left-to-right gradient matching the artwork palette of the
/// villa illustration for [villaId] / [imageUrl].
LinearGradient villaCardGradientForId(
  String villaId, {
  required bool isDark,
  String? imageUrl,
}) {
  final idx = resolveVillaStyleIndex(villaId, imageUrl: imageUrl);
  if (isDark) {
    const endColor = Color(0xFF1A222C);
    const startColors = [
      Color(0xFF16353B), // mint_courtyard (teal glow)
      Color(0xFF33241E), // casa_bloom (terracotta glow)
      Color(0xFF162B3D), // skyline_pool (sky blue glow)
      Color(0xFF183028), // alpine_hideaway (emerald glow)
    ];
    return LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [startColors[idx], endColor],
      stops: const [0.0, 0.72],
    );
  }

  const endColor = Color(0xFFFFFFFF);
  const startColors = [
    Color(0xFFE6F6F4), // mint_courtyard
    Color(0xFFFDF1EA), // casa_bloom
    Color(0xFFEAF4FD), // skyline_pool
    Color(0xFFEAF7F0), // alpine_hideaway
  ];
  return LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [startColors[idx], endColor],
    stops: const [0.0, 0.72],
  );
}

class VillaArtwork extends StatelessWidget {
  final String villaId;
  final String? imageUrl;
  final double size;

  const VillaArtwork({
    super.key,
    required this.villaId,
    this.imageUrl,
    this.size = 76,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        villaAssetForId(villaId, imageUrl: imageUrl),
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) {
          return Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              Icons.villa_rounded,
              size: size * 0.48,
              color: Theme.of(context).colorScheme.primary,
            ),
          );
        },
      ),
    );
  }
}
