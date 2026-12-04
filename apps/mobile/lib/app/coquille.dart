import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/icones/icone.dart';

/// Coquille de l'app : barre de navigation entre les trois surfaces
/// principales (Carte, Parcours, Profil). L'ordre des destinations suit
/// l'ordre des branches dans `router.dart`.
class Coquille extends StatelessWidget {
  const Coquille({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        destinations: const [
          NavigationDestination(
            icon: IconeApp(Icone.uiSectionCarte),
            label: 'Carte',
          ),
          NavigationDestination(
            icon: IconeApp(Icone.uiSectionParcours),
            label: 'Parcours',
          ),
          NavigationDestination(
            icon: IconeApp(Icone.uiSectionProfil),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
