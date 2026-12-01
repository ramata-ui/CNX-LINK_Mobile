import 'package:flutter/material.dart';

import '../../../composants/marque_landing.dart';

// Grand bouton arrondi de la présentation : vert plein, ou vert doux
// pour l'action secondaire (« Passer », « Revoir la présentation »).
class BoutonPresentation extends StatelessWidget {
  const BoutonPresentation({
    super.key,
    required this.libelle,
    required this.surAppui,
    this.secondaire = false,
  });

  final String libelle;
  final VoidCallback surAppui;
  final bool secondaire;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: TextButton(
        onPressed: surAppui,
        style: TextButton.styleFrom(
          backgroundColor: secondaire ? CouleursMarque.vertDoux : CouleursMarque.vertCnx,
          foregroundColor: secondaire ? CouleursMarque.vertProfond : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: styleOutfit(taille: 16, graisse: 600),
        ),
        child: Text(libelle, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
