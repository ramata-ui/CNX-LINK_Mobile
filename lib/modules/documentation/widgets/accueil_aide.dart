import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

// Bloc d'accueil vert pâle, avec la recherche.
class AccueilAide extends StatelessWidget {
  const AccueilAide({super.key, required this.champ, this.resultat});

  final Widget champ;
  final String? resultat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE1EEE7)),
        gradient: const RadialGradient(
          center: Alignment.topLeft,
          radius: 1.6,
          colors: [Color(0xFFE7F5ED), Color(0xFFF5FBF8), Colors.white],
          stops: [0, 0.42, 1],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Comment pouvons-nous vous aider ?',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: CouleursCnx.texte,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Des articles pas à pas pour chaque module de CNX LINK.',
            style: TextStyle(fontSize: 14, height: 1.55, color: Color(0xFF4B5563)),
          ),
          const SizedBox(height: 14),
          champ,
          if (resultat case final texte?) ...[
            const SizedBox(height: 8),
            Text(texte, style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire)),
          ],
        ],
      ),
    );
  }
}
