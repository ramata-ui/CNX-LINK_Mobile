import 'package:flutter/material.dart';

import '../../noyau/theme/couleurs.dart';

// Pastille arrondie à choisir (lieu, horaire, rappel) : vert plein et texte
// blanc une fois choisie, gris-vert très clair sinon.
class PastilleChoix extends StatelessWidget {
  const PastilleChoix({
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
    return Semantics(
      button: true,
      selected: choisie,
      child: Material(
        color: choisie ? CouleursCnx.primaire : const Color(0xFFF1F5F3),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: surAppui,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: Text(
              libelle,
              style: TextStyle(
                fontSize: 14,
                fontWeight: choisie ? FontWeight.w600 : FontWeight.w500,
                color: choisie ? Colors.white : CouleursCnx.texte,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
