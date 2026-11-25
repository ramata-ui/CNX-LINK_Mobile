import 'package:flutter/material.dart';

import '../../../composants/marque_landing.dart';
import '../../../noyau/theme/couleurs.dart';

// Signature en bas de l'écran de démarrage, comme « from Meta » sur WhatsApp :
// « from » en petit gris, puis « CNX 4.0 » avec le « 4.0 » en vert.
class SignatureCnx extends StatelessWidget {
  const SignatureCnx({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'from CNX 4.0',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('from', style: styleOutfit(taille: 13, couleur: CouleursCnx.texteSecondaire)),
          const SizedBox(height: 2),
          Text.rich(
            TextSpan(
              text: 'CNX ',
              style: styleOutfit(taille: 18, graisse: 700, couleur: CouleursCnx.texte),
              children: [
                TextSpan(
                  text: '4.0',
                  style: styleOutfit(taille: 18, graisse: 700, couleur: CouleursCnx.primaire),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
