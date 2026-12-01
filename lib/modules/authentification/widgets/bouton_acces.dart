import 'package:flutter/material.dart';

import '../../../composants/marque_landing.dart';

// Grand bouton vert arrondi des écrans d'accès, avec un rond de chargement.
class BoutonAcces extends StatelessWidget {
  const BoutonAcces({
    super.key,
    required this.libelle,
    required this.surAppui,
    this.enChargement = false,
  });

  final String libelle;
  final VoidCallback surAppui;
  final bool enChargement;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: TextButton(
        onPressed: enChargement ? null : surAppui,
        style: TextButton.styleFrom(
          backgroundColor: CouleursMarque.vertCnx,
          foregroundColor: Colors.white,
          disabledBackgroundColor: CouleursMarque.vertCnx.withValues(alpha: 0.6),
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: styleOutfit(taille: 16, graisse: 600),
        ),
        child: enChargement
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
              )
            : Text(libelle, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
