import 'package:flutter/material.dart';

import '../../../composants/marque_landing.dart';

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
          Text('from', style: styleOutfit(taille: 13, couleur: CouleursMarque.ardoise)),
          const SizedBox(height: 2),
          const MotCnx(),
        ],
      ),
    );
  }
}
