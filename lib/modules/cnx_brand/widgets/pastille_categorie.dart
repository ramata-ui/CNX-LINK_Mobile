import 'package:flutter/material.dart';

import '../../../composants/defilement.dart';
import '../../../noyau/theme/couleurs.dart';

class PastilleCategorie extends StatelessWidget {
  const PastilleCategorie({
    super.key,
    required this.libelle,
    required this.actif,
    required this.surAppui,
  });

  final String libelle;
  final bool actif;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return ElementDefilant(
      constructeur: (reveler) => Material(
        // Comme la maquette : pilule blanche, noire quand elle est choisie.
        color: actif ? const Color(0xFF231F20) : CouleursCnx.surface,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            reveler();
            surAppui();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              libelle,
              style: TextStyle(
                color: actif ? Colors.white : CouleursCnx.texteCorps,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
