import 'package:flutter/material.dart';

class PresetAvatarSpec {
  final String id;
  final String label;
  final String collection;
  final Color circleColor;

  const PresetAvatarSpec({
    required this.id,
    required this.label,
    required this.collection,
    required this.circleColor,
  });

  String get photoUrlValue => 'preset:$id';
  String get assetPath => 'assets/avatars/$id.webp';
}

const List<PresetAvatarSpec> kPresetAvatars = [
  // Campus (1-12)
  PresetAvatarSpec(id: 'night_owl', label: 'Night Owl', collection: 'campus', circleColor: Color(0xFFB9ABFB)),
  PresetAvatarSpec(id: 'chill_panda', label: 'Chill Panda', collection: 'campus', circleColor: Color(0xFF94E3CF)),
  PresetAvatarSpec(id: 'astro_cat', label: 'Astro Cat', collection: 'campus', circleColor: Color(0xFFFFD69C)),
  PresetAvatarSpec(id: 'chai_ninja', label: 'Chai Ninja', collection: 'campus', circleColor: Color(0xFF9ACCFB)),
  PresetAvatarSpec(id: 'maggi_2am', label: '2 AM Maggi', collection: 'campus', circleColor: Color(0xFFFFE2AC)),
  PresetAvatarSpec(id: 'backbencher', label: 'Backbencher', collection: 'campus', circleColor: Color(0xFF9BD9E0)),
  PresetAvatarSpec(id: 'canteen_boss', label: 'Canteen Boss', collection: 'campus', circleColor: Color(0xFFF6B8CD)),
  PresetAvatarSpec(id: 'basshead', label: 'Basshead', collection: 'campus', circleColor: Color(0xFFB2E7C6)),
  PresetAvatarSpec(id: 'pixel_ghost', label: 'Pixel Ghost', collection: 'campus', circleColor: Color(0xFFA2C9FA)),
  PresetAvatarSpec(id: 'coffee_zombie', label: 'Exam Survivor', collection: 'campus', circleColor: Color(0xFFFFCCD8)),
  PresetAvatarSpec(id: 'street_skater', label: 'Street Skater', collection: 'campus', circleColor: Color(0xFFB5E9E7)),
  PresetAvatarSpec(id: 'meme_lord', label: 'Meme Lord', collection: 'campus', circleColor: Color(0xFFEDCEFF)),

  // Pals (13-24)
  PresetAvatarSpec(id: 'honey_bear', label: 'Honey Bear', collection: 'pals', circleColor: Color(0xFF9BD9E0)),
  PresetAvatarSpec(id: 'berry_bunny', label: 'Berry Bunny', collection: 'pals', circleColor: Color(0xFFF6B8CD)),
  PresetAvatarSpec(id: 'biscuit_corgi', label: 'Biscuit Corgi', collection: 'pals', circleColor: Color(0xFFB2E7C6)),
  PresetAvatarSpec(id: 'pink_axolotl', label: 'Pink Axolotl', collection: 'pals', circleColor: Color(0xFFA2C9FA)),
  PresetAvatarSpec(id: 'sunny_duck', label: 'Sunny Duck', collection: 'pals', circleColor: Color(0xFFFFCCD8)),
  PresetAvatarSpec(id: 'scarf_panda', label: 'Scarf Panda', collection: 'pals', circleColor: Color(0xFFB5E9E7)),
  PresetAvatarSpec(id: 'dino_mochi', label: 'Dino Mochi', collection: 'pals', circleColor: Color(0xFFEDCEFF)),
  PresetAvatarSpec(id: 'star_seal', label: 'Star Seal', collection: 'pals', circleColor: Color(0xFFB9ABFB)),
  PresetAvatarSpec(id: 'tiny_trumpet', label: 'Tiny Elephant', collection: 'pals', circleColor: Color(0xFF94E3CF)),
  PresetAvatarSpec(id: 'citrus_capy', label: 'Citrus Capy', collection: 'pals', circleColor: Color(0xFFFFD69C)),
  PresetAvatarSpec(id: 'snow_penguin', label: 'Snow Penguin', collection: 'pals', circleColor: Color(0xFF9ACCFB)),
  PresetAvatarSpec(id: 'daisy_lamb', label: 'Daisy Lamb', collection: 'pals', circleColor: Color(0xFFFFE2AC)),

  // Style (25-36)
  PresetAvatarSpec(id: 'midnight_quiff', label: 'Midnight Quiff', collection: 'style', circleColor: Color(0xFFB5E9E7)),
  PresetAvatarSpec(id: 'gold_hoops', label: 'Gold Hoops', collection: 'style', circleColor: Color(0xFFEDCEFF)),
  PresetAvatarSpec(id: 'lilac_turban', label: 'Lilac Turban', collection: 'style', circleColor: Color(0xFFB9ABFB)),
  PresetAvatarSpec(id: 'ruby_shades', label: 'Ruby Shades', collection: 'style', circleColor: Color(0xFF94E3CF)),
  PresetAvatarSpec(id: 'golden_curls', label: 'Golden Curls', collection: 'style', circleColor: Color(0xFFFFD69C)),
  PresetAvatarSpec(id: 'silver_slick', label: 'Silver Slick', collection: 'style', circleColor: Color(0xFF9ACCFB)),
  PresetAvatarSpec(id: 'rose_hijab', label: 'Rose Hijab', collection: 'style', circleColor: Color(0xFFFFE2AC)),
  PresetAvatarSpec(id: 'sunset_beats', label: 'Sunset Beats', collection: 'style', circleColor: Color(0xFF9BD9E0)),
  PresetAvatarSpec(id: 'teal_beanie', label: 'Teal Beanie', collection: 'style', circleColor: Color(0xFFF6B8CD)),
  PresetAvatarSpec(id: 'marigold_braid', label: 'Marigold Braid', collection: 'style', circleColor: Color(0xFFB2E7C6)),
  PresetAvatarSpec(id: 'varsity_cap', label: 'Varsity Cap', collection: 'style', circleColor: Color(0xFFA2C9FA)),
  PresetAvatarSpec(id: 'violet_pixie', label: 'Violet Pixie', collection: 'style', circleColor: Color(0xFFFFCCD8)),

  // Funk (37-48)
  PresetAvatarSpec(id: 'space_jam', label: 'Space Jam', collection: 'funk', circleColor: Color(0xFF9ACCFB)),
  PresetAvatarSpec(id: 'bubble_llama', label: 'Bubble Llama', collection: 'funk', circleColor: Color(0xFFFFE2AC)),
  PresetAvatarSpec(id: 'glitch_tv', label: 'Glitch TV', collection: 'funk', circleColor: Color(0xFF9BD9E0)),
  PresetAvatarSpec(id: 'dj_octopus', label: 'DJ Octopus', collection: 'funk', circleColor: Color(0xFFF6B8CD)),
  PresetAvatarSpec(id: 'frosty_fangs', label: 'Frosty Fangs', collection: 'funk', circleColor: Color(0xFFB2E7C6)),
  PresetAvatarSpec(id: 'hot_chilli', label: 'Hot Chilli', collection: 'funk', circleColor: Color(0xFFA2C9FA)),
  PresetAvatarSpec(id: 'turbo_duck', label: 'Turbo Duck', collection: 'funk', circleColor: Color(0xFFFFCCD8)),
  PresetAvatarSpec(id: 'punk_puffer', label: 'Punk Puffer', collection: 'funk', circleColor: Color(0xFFB5E9E7)),
  PresetAvatarSpec(id: 'daisy_wink', label: 'Daisy Wink', collection: 'funk', circleColor: Color(0xFFEDCEFF)),
  PresetAvatarSpec(id: 'velvet_bat', label: 'Velvet Bat', collection: 'funk', circleColor: Color(0xFFB9ABFB)),
  PresetAvatarSpec(id: 'pizza_boss', label: 'Pizza Boss', collection: 'funk', circleColor: Color(0xFF94E3CF)),
  PresetAvatarSpec(id: 'fuzzy_pop', label: 'Fuzzy Pop', collection: 'funk', circleColor: Color(0xFFFFD69C)),

  // Duos (49-60)
  PresetAvatarSpec(id: 'date_night', label: 'Date Night', collection: 'duos', circleColor: Color(0xFFA2C9FA)),
  PresetAvatarSpec(id: 'study_buddies', label: 'Study Buddies', collection: 'duos', circleColor: Color(0xFFFFCCD8)),
  PresetAvatarSpec(id: 'wedding_glow', label: 'Wedding Glow', collection: 'duos', circleColor: Color(0xFFB5E9E7)),
  PresetAvatarSpec(id: 'winter_crush', label: 'Winter Crush', collection: 'duos', circleColor: Color(0xFFEDCEFF)),
  PresetAvatarSpec(id: 'peach_and_ink', label: 'Peach & Ink', collection: 'duos', circleColor: Color(0xFFB9ABFB)),
  PresetAvatarSpec(id: 'cap_and_curls', label: 'Cap & Curls', collection: 'duos', circleColor: Color(0xFF94E3CF)),
  PresetAvatarSpec(id: 'lavender_love', label: 'Lavender Love', collection: 'duos', circleColor: Color(0xFFFFD69C)),
  PresetAvatarSpec(id: 'player_two', label: 'Player Two', collection: 'duos', circleColor: Color(0xFF9ACCFB)),
  PresetAvatarSpec(id: 'yin_and_yang', label: 'Yin & Yang', collection: 'duos', circleColor: Color(0xFFFFE2AC)),
  PresetAvatarSpec(id: 'bear_hugs', label: 'Bear Hugs', collection: 'duos', circleColor: Color(0xFF9BD9E0)),
  PresetAvatarSpec(id: 'duck_duet', label: 'Duck Duet', collection: 'duos', circleColor: Color(0xFFF6B8CD)),
  PresetAvatarSpec(id: 'fox_and_bunny', label: 'Fox & Bunny', collection: 'duos', circleColor: Color(0xFFB2E7C6)),
];

PresetAvatarSpec? findPresetAvatar(String? photoUrl) {
  if (photoUrl == null || !photoUrl.startsWith('preset:')) return null;
  final id = photoUrl.substring('preset:'.length);
  for (final spec in kPresetAvatars) {
    if (spec.id == id) return spec;
  }
  return null;
}

class UserAvatar extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final double radius;

  const UserAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final preset = findPresetAvatar(photoUrl);
    if (preset != null) {
      return Container(
        width: radius * 2,
        height: radius * 2,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: preset.circleColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.16),
              blurRadius: (radius * 0.45).clamp(6.0, 18.0),
              offset: Offset(0, (radius * 0.14).clamp(2.0, 6.0)),
            ),
          ],
        ),
        child: ClipOval(
          child: Padding(
            padding: EdgeInsets.all(radius * 0.08),
            child: Image.asset(
              preset.assetPath,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) {
                final initial = name.trim().isNotEmpty
                    ? name.trim()[0].toUpperCase()
                    : '?';
                return Center(
                  child: Text(
                    initial,
                    style: TextStyle(
                      fontSize: radius * 0.85,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1A202C),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
    }

    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: radius,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: radius * 0.85,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
