import 'package:flutter/material.dart';

import '../../composants/barre_bas.dart';
import '../../composants/menu_lateral.dart';

// Cadre commun aux cinq onglets : menu ☰ à gauche et barre du bas.
// La page de l'onglet s'affiche au milieu et place elle-même son en-tête.
class CoquillePrincipale extends StatelessWidget {
  const CoquillePrincipale({super.key, required this.cheminActuel, required this.enfant});

  final String cheminActuel;
  final Widget enfant;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const MenuLateral(),
      drawerScrimColor: const Color(0x99111928),
      body: enfant,
      bottomNavigationBar: BarreBas(cheminActuel: cheminActuel),
    );
  }
}
