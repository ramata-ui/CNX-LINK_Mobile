import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../composants/barre_bas.dart';
import '../../composants/menu_lateral.dart';

// Cadre commun aux cinq onglets : menu ☰ à gauche et barre du bas.
// La page de l'onglet s'affiche au milieu et place elle-même son en-tête.
// Sur un onglet, glisser vers la gauche ouvre l'onglet de droite, et inversement.
class CoquillePrincipale extends StatelessWidget {
  const CoquillePrincipale({super.key, required this.cheminActuel, required this.enfant});

  final String cheminActuel;
  final Widget enfant;

  // Vitesse minimale (px/s) pour qu'un glissement change d'onglet, et pas un simple effleurement.
  static const _vitesseMinimale = 300.0;

  void _glisser(BuildContext context, DragEndDetails details) {
    final vitesse = details.primaryVelocity ?? 0;
    if (vitesse.abs() < _vitesseMinimale) return;
    final chemins = BarreBas.chemins;
    final index = chemins.indexOf(cheminActuel);
    if (index < 0) return;
    final cible = index + (vitesse < 0 ? 1 : -1);
    if (cible >= 0 && cible < chemins.length) context.go(chemins[cible]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const MenuLateral(),
      drawerScrimColor: const Color(0x99111928),
      // Une rangée qui défile sur le côté (pastilles, onglets) garde son glissement :
      // elle gagne le geste quand il commence sur elle.
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (details) => _glisser(context, details),
        child: enfant,
      ),
      bottomNavigationBar: BarreBas(cheminActuel: cheminActuel),
    );
  }
}
