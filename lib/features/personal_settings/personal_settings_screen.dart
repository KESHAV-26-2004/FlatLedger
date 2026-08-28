import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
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

    final currentTheme =
    ref.watch(themeProvider);

    return Scaffold(

      appBar: AppBar(
        title: const Text(
          "Personal Settings",
        ),
      ),

      body: ListView(
        padding:
        const EdgeInsets.all(20),

        children: [

          // =====================================================
          // APPEARANCE
          // =====================================================

          _SettingSection(
            title: "Appearance",
            highlighted:
            highlighted ==
                PersonalSettingHighlight.appearance,

            child: Card(
              child: ListTile(

                leading: const Icon(
                  Icons.palette_outlined,
                ),

                title: const Text(
                  "Appearance",
                ),

                subtitle: Text(
                  _themeName(currentTheme),
                ),

                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                ),

                onTap: () {

                  _showThemePicker(
                    context,
                    currentTheme,
                  );

                },
              ),
            ),
          ),

          const SizedBox(height: 30),

          // =====================================================
          // PROFILE
          // =====================================================

          _SettingSection(
            title: "Account",
            highlighted:
            highlighted ==
                PersonalSettingHighlight.profile,

            child: Card(
              child: ListTile(

                leading: const Icon(
                  Icons.person_outline,
                ),

                title: const Text(
                  "Profile",
                ),

                subtitle: const Text(
                  "Manage your personal information",
                ),

                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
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

          const SizedBox(height: 35),

          _SettingSection(
            title: "Account actions",
            highlighted:
            highlighted == PersonalSettingHighlight.logout,
            child: Card(
              child: ListTile(
                leading: const Icon(
                  Icons.logout,
                ),
                title: const Text(
                  "Log out",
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


  String _themeName(ThemeMode mode) {

    switch (mode) {

      case ThemeMode.light:
        return "Light";

      case ThemeMode.dark:
        return "Dark";

      case ThemeMode.system:
        return "System default";
    }
  }


  void _showThemePicker(
      BuildContext context,
      ThemeMode currentTheme,
      ) {

    showModalBottomSheet(
      context: context,

      builder: (context) {

        return SafeArea(
          child: Column(
            mainAxisSize:
            MainAxisSize.min,

            children: [

              const Padding(
                padding: EdgeInsets.all(20),
                child: Align(
                  alignment:
                  Alignment.centerLeft,
                  child: Text(
                    "Appearance",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight:
                      FontWeight.bold,
                    ),
                  ),
                ),
              ),

              _ThemeOption(
                icon:
                Icons.light_mode_outlined,
                title: "Light",
                value: ThemeMode.light,
                selectedTheme:
                currentTheme,
                onTap: () {

                  ref
                      .read(
                    themeProvider.notifier,
                  )
                      .setTheme(
                    ThemeMode.light,
                  );

                  Navigator.pop(context);
                },
              ),

              _ThemeOption(
                icon:
                Icons.dark_mode_outlined,
                title: "Dark",
                value: ThemeMode.dark,
                selectedTheme:
                currentTheme,
                onTap: () {

                  ref
                      .read(
                    themeProvider.notifier,
                  )
                      .setTheme(
                    ThemeMode.dark,
                  );

                  Navigator.pop(context);
                },
              ),

              _ThemeOption(
                icon:
                Icons.settings_brightness_outlined,
                title: "System default",
                value: ThemeMode.system,
                selectedTheme:
                currentTheme,
                onTap: () {

                  ref
                      .read(
                    themeProvider.notifier,
                  )
                      .setTheme(
                    ThemeMode.system,
                  );

                  Navigator.pop(context);
                },
              ),

              const SizedBox(height: 10),
            ],
          ),
        );
      },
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


// =============================================================
// THEME OPTION
// =============================================================

class _ThemeOption
    extends StatelessWidget {

  final IconData icon;
  final String title;
  final ThemeMode value;
  final ThemeMode selectedTheme;
  final VoidCallback onTap;

  const _ThemeOption({

    required this.icon,
    required this.title,
    required this.value,
    required this.selectedTheme,
    required this.onTap,

  });

  @override
  Widget build(
      BuildContext context,
      ) {

    return ListTile(

      leading: Icon(icon),

      title: Text(title),

      trailing: Radio<ThemeMode>(
        value: value,
        groupValue: selectedTheme,

        onChanged: (_) {
          onTap();
        },
      ),

      onTap: onTap,
    );
  }
}