import 'package:flatledger/features/help/help_screen.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../../core/widgets/theme_reveal_host.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../providers/current_user_provider.dart';
import '../../../providers/theme_provider.dart';
import 'screens/profile_screen.dart';

enum PersonalSettingHighlight {
  none,
  appearance,
  profile,
  logout,
}

class PersonalSettingsScreen extends ConsumerStatefulWidget {

  final PersonalSettingHighlight highlight;

  const PersonalSettingsScreen({
    super.key,
    this.highlight =
        PersonalSettingHighlight.none,
  });

  @override
  ConsumerState<PersonalSettingsScreen> createState() =>
      _PersonalSettingsScreenState();
}

class _PersonalSettingsScreenState
    extends ConsumerState<PersonalSettingsScreen> {

  final GlobalKey _appearanceIconKey = GlobalKey();
  final GlobalKey _lightPreviewKey = GlobalKey();
  final GlobalKey _darkPreviewKey = GlobalKey();

  PersonalSettingHighlight highlighted =
      PersonalSettingHighlight.none;

  Timer? _highlightTimer;

  @override
  void initState() {
    super.initState();

    highlighted = widget.highlight;

    if (widget.highlight !=
        PersonalSettingHighlight.none) {

      _highlightTimer = Timer(
        const Duration(
          milliseconds: 800,
        ),
            () {

          if (mounted) {
            setState(() {
              highlighted =
                  PersonalSettingHighlight.none;
            });
          }

        },
      );
    }
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(
      BuildContext context,
      ) {

    final userAsync = ref.watch(currentUserProvider);
    final profile = userAsync.asData?.value;

    return Scaffold(

      appBar: AppBar(),

      body: ListView(
        padding:
        const EdgeInsets.fromLTRB(20, 4, 20, 24),

        children: [
          const Text(
            "Personal Settings",
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          // =====================================================
          // ACCOUNT (PROFILE FIRST LIKE DESIGN)
          // =====================================================

          _SettingSection(
            title: "Account",
            highlighted:
            highlighted ==
                PersonalSettingHighlight.profile,

            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: UserAvatar(
                  name: profile?.name ?? 'User',
                  photoUrl: profile?.photoUrl,
                  radius: 24,
                ),
                title: Text(
                  profile?.name ?? "Profile",
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                subtitle: const Text(
                  "Manage your profile",
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ProfileScreen(),
                    ),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 26),

          // =====================================================
          // APPEARANCE
          // =====================================================

          _SettingSection(
            title: "Appearance",
            highlighted:
            highlighted ==
                PersonalSettingHighlight.appearance,

            child: Builder(
              builder: (context) {
                final isDark =
                    Theme.of(context).brightness == Brightness.dark;
                final nextMode =
                    isDark ? ThemeMode.light : ThemeMode.dark;

                void switchWithReveal(ThemeMode targetMode, GlobalKey key) {
                  final origin = globalCenterOfKey(key);
                  final host = ThemeRevealHost.of(context);
                  if (host != null) {
                    host.switchTheme(
                      newMode: targetMode,
                      origin: origin,
                    );
                  } else {
                    ref.read(themeProvider.notifier).setTheme(targetMode);
                  }
                }

                return Card(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: _ThemePhonePreview(
                                previewKey: _lightPreviewKey,
                                label: "Light",
                                previewDark: false,
                                selected: !isDark,
                                onTap: () {
                                  if (isDark) {
                                    switchWithReveal(
                                      ThemeMode.light,
                                      _lightPreviewKey,
                                    );
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: _ThemePhonePreview(
                                previewKey: _darkPreviewKey,
                                label: "Dark",
                                previewDark: true,
                                selected: isDark,
                                onTap: () {
                                  if (!isDark) {
                                    switchWithReveal(
                                      ThemeMode.dark,
                                      _darkPreviewKey,
                                    );
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(
                          isDark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          key: _appearanceIconKey,
                        ),
                        title: Text(
                          isDark
                              ? "Switch to Day Mode"
                              : "Switch to Night Mode",
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => switchWithReveal(
                          nextMode,
                          _appearanceIconKey,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 26),

          _SettingSection(
            title: 'Help & Support',
            highlighted: false,
            child: Card(
              child: Column(
                children: [
                  for (final topic in [EmailTopic.support, EmailTopic.problem, EmailTopic.feedback])
                    ListTile(
                      leading: Icon(switch (topic) {
                        EmailTopic.problem => Icons.bug_report_outlined,
                        EmailTopic.feedback => Icons.chat_bubble_outline_rounded,
                        _ => Icons.support_agent_rounded,
                      }),
                      title: Text(topic.label),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => openHelp(context, HelpPage.support, topic: topic),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),
          _SettingSection(
            title: 'Legal & Privacy',
            highlighted: false,
            child: Card(
              child: Column(
                children: [
                  for (final page in [HelpPage.privacy, HelpPage.terms, HelpPage.deletion])
                    ListTile(
                      leading: Icon(switch (page) {
                        HelpPage.privacy => Icons.privacy_tip_outlined,
                        HelpPage.terms => Icons.description_outlined,
                        _ => Icons.person_remove_outlined,
                      }),
                      title: Text(page.title),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => openHelp(context, page),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),
          _SettingSection(
            title: 'About',
            highlighted: false,
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text('About FlatLedger'),
                subtitle: const AppVersion(),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => openHelp(context, HelpPage.about),
              ),
            ),
          ),
          const SizedBox(height: 26),

          _SettingSection(
            title: "Account actions",
            highlighted:
            highlighted == PersonalSettingHighlight.logout,
            child: Card(
              child: ListTile(
                leading: Icon(
                  Icons.logout,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  "Log out",
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  "Sign out of this device",
                ),
                onTap: () async {
                  await ref
                      .read(authControllerProvider)
                      .logout();
                },
              ),
            ),
          ),

        ],
      ),
    );
  }
}


// =============================================================
// HIGHLIGHT WRAPPER
// =============================================================

class _SettingSection extends StatelessWidget {

  final String title;
  final Widget child;
  final bool highlighted;

  const _SettingSection({
    required this.title,
    required this.child,
    required this.highlighted,
  });

  @override
  Widget build(
      BuildContext context,
      ) {

    final primary =
        Theme.of(context)
            .colorScheme
            .primary;

    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.start,

      children: [

        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight:
            FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        AnimatedContainer(
          duration:
          const Duration(
            milliseconds: 180,
          ),

          decoration: BoxDecoration(
            borderRadius:
            BorderRadius.circular(14),

            border: highlighted
                ? Border.all(
              color: primary,
              width: 2,
            )
                : null,

            boxShadow: highlighted
                ? [
              BoxShadow(
                color: primary
                    .withValues(
                  alpha: 0.25,
                ),
                blurRadius: 14,
                spreadRadius: 2,
              ),
            ]
                : null,
          ),

          child: child,
        ),
      ],
    );
  }
}

class _ThemePhonePreview extends StatelessWidget {
  final GlobalKey previewKey;
  final String label;
  final bool previewDark;
  final bool selected;
  final VoidCallback onTap;

  const _ThemePhonePreview({
    required this.previewKey,
    required this.label,
    required this.previewDark,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = previewDark ? const Color(0xFF0F1419) : const Color(0xFFF7FAFC);
    final surface = previewDark ? const Color(0xFF2D3748) : const Color(0xFFE2E8F0);
    final accent = previewDark ? const Color(0xFF4FD1C5) : const Color(0xFF38B2AC);
    final waveAsset = previewDark
        ? 'assets/balance/wave_dark.webp'
        : 'assets/balance/wave_light.webp';

    return GestureDetector(
      key: previewKey,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 132,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? scheme.primary
                    : scheme.outline.withValues(alpha: 0.45),
                width: selected ? 2.2 : 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 6,
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    height: 44,
                    width: double.infinity,
                    child: Image.asset(
                      waveAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => ColoredBox(color: accent),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 18,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    for (var i = 0; i < 3; i++) ...[
                      Expanded(
                        child: Container(
                          height: 18,
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                      if (i < 2) const SizedBox(width: 4),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? scheme.primary : Colors.transparent,
                  border: Border.all(
                    color: selected ? scheme.primary : scheme.outline,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? Icon(
                        Icons.check,
                        size: 12,
                        color: scheme.onPrimary,
                      )
                    : null,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}