import 'package:flutter/material.dart';

import '../../../composants/defilement.dart';
import '../../../noyau/theme/couleurs.dart';

// Filtre en petite pastille sous l'en-tête.
class PastilleFiltre extends StatelessWidget {
  const PastilleFiltre({
    super.key,
    required this.libelle,
    required this.choisie,
    required this.surAppui,
  });

  final String libelle;
  final bool choisie;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: choisie ? CouleursCnx.primaireClair : CouleursCnx.surface,
        shape: StadiumBorder(
          side: BorderSide(color: choisie ? CouleursCnx.primaireVif : const Color(0xFFE2E5E9)),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            revelerElement(context);
            surAppui();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: Text(
              libelle,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: choisie ? CouleursCnx.primaire : const Color(0xFF6B7280),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
