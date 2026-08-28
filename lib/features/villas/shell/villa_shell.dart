import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/villa_settings_screen.dart';
import '../../../providers/active_villa_provider.dart';
import '../villa_home/villa_home_screen.dart';
import '../people/people_screen.dart';
import '../history/history_screen.dart';
import '../../../providers/villa_navigation_provider.dart';

class VillaShell extends ConsumerStatefulWidget {

  const VillaShell({
    super.key,
  });

  @override
  ConsumerState<VillaShell> createState() =>
      _VillaShellState();

}


class _VillaShellState extends ConsumerState<VillaShell> {

  @override
  Widget build(BuildContext context) {

    final villa =
    ref.watch(activeVillaProvider);

    final currentIndex =
    ref.watch(villaNavigationProvider);

    final pages = [

      const VillaHomeScreen(),

      const PeopleScreen(),

      HistoryScreen(
        villaId:
        villa?.villa.id ?? "",
      ),

      const VillaSettingsScreen(),

    ];

    return Scaffold(

      appBar: AppBar(

        title: Text(
          villa?.villa.name ?? "Villa",
        ),

        leading: IconButton(

          icon: const Icon(
            Icons.arrow_back,
          ),

          onPressed: () {
            Navigator.pop(context);
          },

        ),

      ),

      body:
      pages[currentIndex],

      bottomNavigationBar:
      NavigationBar(

        selectedIndex:
        currentIndex,

        onDestinationSelected:
            (index) {
              ref
                  .read(villaNavigationProvider.notifier)
                  .setIndex(index);
        },

        destinations: const [

          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: "Home",
          ),

          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: "People",
          ),

          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: "History",
          ),

          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: "Villa",
          ),

        ],

      ),

    );

  }

}