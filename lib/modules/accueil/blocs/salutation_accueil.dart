import 'package:flutter/material.dart';

import '../../../composants/linky.dart';
import '../../../noyau/theme/couleurs.dart';

// Titre du tableau de bord : « Bonjour, Awa » avec Linky qui fait coucou,
// et une phrase grise en dessous.
class SalutationAccueil extends StatelessWidget {
  const SalutationAccueil({super.key, required this.prenom});

  final String prenom;

  @override
  Widget build(BuildContext context) {
    final nom = prenom.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                nom.isEmpty ? 'Bonjour' : 'Bonjour, $nom',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: CouleursCnx.texte,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const ImageLinky(ExpressionLinky.coucou),
          ],
        ),
        const SizedBox(height: 2),
        const Text(
          'Voici l’essentiel de votre activité.',
          style: TextStyle(fontSize: 14, color: CouleursCnx.texteSecondaire),
        ),
      ],
    );
  }
}
