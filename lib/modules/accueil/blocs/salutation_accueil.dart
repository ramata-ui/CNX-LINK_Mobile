import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

// Titre du tableau de bord : « Bonjour, Awa » et une phrase grise en dessous.
class SalutationAccueil extends StatelessWidget {
  const SalutationAccueil({super.key, required this.prenom});

  final String prenom;

  @override
  Widget build(BuildContext context) {
    final nom = prenom.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          nom.isEmpty ? 'Bonjour' : 'Bonjour, $nom',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1.2,
            color: CouleursCnx.texte,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Voici l’essentiel de votre activité.',
          style: TextStyle(fontSize: 14, color: CouleursCnx.texteSecondaire),
        ),
      ],
    );
  }
}
