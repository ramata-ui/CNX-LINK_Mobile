import 'package:flutter/material.dart';

import '../../../composants/marque_landing.dart';

// « Pas encore de compte ? Demander un accès », centré sous le bouton de connexion.
class LienDemandeAcces extends StatelessWidget {
  const LienDemandeAcces({super.key, required this.surAppui});

  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Pas encore de compte ?', style: styleOutfit(couleur: CouleursMarque.ardoise)),
        TextButton(
          onPressed: surAppui,
          style: TextButton.styleFrom(
            foregroundColor: CouleursMarque.vertCnx,
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
          child: Text('Demander un accès', style: styleOutfit(graisse: 600)),
        ),
      ],
    );
  }
}
