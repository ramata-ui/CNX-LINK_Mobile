import 'package:flutter/material.dart';

import '../../../composants/marque_landing.dart';
import 'bouton_presentation.dart';

typedef ContenuPresentation = ({String animation, String titre, String accent, String texte});

// Bas de la présentation : gros titre centré avec sa fin en vert, une phrase
// grise, les points de progression puis deux boutons empilés.
class PiedPresentation extends StatelessWidget {
  const PiedPresentation({
    super.key,
    required this.contenu,
    required this.page,
    required this.total,
    required this.surSuivant,
    required this.surPasser,
    required this.surRevoir,
  });

  final ContenuPresentation contenu;
  final int page;
  final int total;
  final VoidCallback surSuivant;
  final VoidCallback surPasser;
  final VoidCallback surRevoir;

  @override
  Widget build(BuildContext context) {
    final dernier = page == total - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: contenu.titre),
              // Fin du titre en vert, mais le point final reste noir.
              TextSpan(
                text: contenu.accent.endsWith('.')
                    ? contenu.accent.substring(0, contenu.accent.length - 1)
                    : contenu.accent,
                style: const TextStyle(color: CouleursMarque.vertCnx),
              ),
              if (contenu.accent.endsWith('.')) const TextSpan(text: '.'),
            ],
          ),
          textAlign: TextAlign.center,
          style: styleOutfit(
            taille: 34,
            graisse: 700,
            couleur: CouleursMarque.encre,
            hauteur: 1.05,
            espacement: -0.5,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          contenu.texte,
          textAlign: TextAlign.center,
          style: styleOutfit(couleur: CouleursMarque.ardoise, hauteur: 1.5),
        ),
        const SizedBox(height: 22),
        Center(
          child: PointsPresentation(page: page, total: total),
        ),
        const SizedBox(height: 24),
        BoutonPresentation(libelle: dernier ? 'Commencer' : 'Suivant', surAppui: surSuivant),
        const SizedBox(height: 10),
        BoutonPresentation(
          libelle: dernier ? 'Revoir la présentation' : 'Passer',
          surAppui: dernier ? surRevoir : surPasser,
          secondaire: true,
        ),
      ],
    );
  }
}

// Points de progression : noir et un peu plus gros pour la page affichée.
class PointsPresentation extends StatelessWidget {
  const PointsPresentation({super.key, required this.page, required this.total});

  final int page;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Étape ${page + 1} sur $total',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          for (var i = 0; i < total; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: i == page ? 8 : 6,
              height: i == page ? 8 : 6,
              decoration: BoxDecoration(
                color: i == page ? CouleursMarque.encre : const Color(0xFFA9B4AE),
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
