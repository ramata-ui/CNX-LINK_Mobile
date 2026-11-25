import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

// Icône d'un module dans son carré vert pâle.
class IconeModule extends StatelessWidget {
  const IconeModule({super.key, required this.icone, this.taille = 36});

  final IconData icone;
  final double taille;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(
        color: const Color(0xFFF2F8F5),
        borderRadius: BorderRadius.circular(taille * 0.28),
      ),
      child: Icon(icone, size: taille * 0.5, color: CouleursCnx.primaireVif),
    );
  }
}
