import 'package:flutter/material.dart';

import '../../../composants/marque_landing.dart';

typedef ContenuPresentation = ({String surTitre, String titre, String accent, String texte});

// Bas de la présentation, centré sur fond blanc : petit titre vert, titre foncé
// avec sa fin en vert, une phrase grise, points de progression et bouton vert.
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
          textAlign: TextAlign.center,
          style: styleOutfit(
            taille: 12,
            graisse: 600,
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
            ],
          ),
          textAlign: TextAlign.center,
          style: styleOutfit(
            taille: 20,
            graisse: 600,
            couleur: CouleursMarque.encre,
            hauteur: 1.2,
            espacement: -0.3,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          contenu.texte,
          textAlign: TextAlign.center,
          style: styleOutfit(graisse: 300, couleur: CouleursMarque.ardoise, hauteur: 1.5),
        ),
        const SizedBox(height: 20),
        Center(
          child: PointsPresentation(page: page, total: total),
        ),
        const SizedBox(height: 18),
        BoutonMarque(libelle: page == total - 1 ? 'Commencer' : 'Suivant', surAppui: surSuivant),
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
        spacing: 6,
        children: [
          for (var i = 0; i < total; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: i == page ? 22 : 7,
              height: 7,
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
