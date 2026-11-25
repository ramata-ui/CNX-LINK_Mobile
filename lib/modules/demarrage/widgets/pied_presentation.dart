import 'package:flutter/material.dart';

import '../../../composants/marque_landing.dart';

typedef ContenuPresentation = ({String surTitre, String titre, String accent, String texte});

// Bas de la présentation, sur fond blanc : sur-titre vert, titre foncé avec
// sa partie en vert, texte gris, points de progression et bouton vert.
class PiedPresentation extends StatelessWidget {
  const PiedPresentation({
    super.key,
    required this.contenu,
    required this.page,
    required this.total,
    required this.surSuivant,
  });

  final ContenuPresentation contenu;
  final int page;
  final int total;
  final VoidCallback surSuivant;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          contenu.surTitre.toUpperCase(),
          style: styleOutfit(
            taille: 12.5,
            graisse: 700,
            couleur: CouleursMarque.vertCnx,
            espacement: 1,
          ),
        ),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: contenu.titre),
              TextSpan(
                text: contenu.accent,
                style: const TextStyle(color: CouleursMarque.vertCnx),
              ),
              const TextSpan(text: '.'),
            ],
          ),
          style: styleOutfit(
            taille: 25,
            graisse: 700,
            couleur: CouleursMarque.encre,
            hauteur: 1.15,
            espacement: -0.4,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          contenu.texte,
          style: styleOutfit(couleur: CouleursMarque.ardoise, hauteur: 1.55),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            PointsPresentation(page: page, total: total),
            const SizedBox(width: 16),
            Expanded(
              child: BoutonMarque(
                libelle: page == total - 1 ? 'Commencer' : 'Suivant',
                surAppui: surSuivant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// Points de progression : vert allongé pour la page affichée, gris pour les autres.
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
        children: [
          for (var i = 0; i < total; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 6),
              width: i == page ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == page ? CouleursMarque.vertCnx : CouleursMarque.bordureBouton,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
