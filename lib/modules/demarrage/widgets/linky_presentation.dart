import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../composants/linky.dart';

// Haut d'une page de présentation : Linky animé (WebP à fond transparent, tiré
// des vidéos de la présentation), avec son rond vert doux, joué comme un GIF.
class LinkyPresentation extends StatelessWidget {
  const LinkyPresentation({super.key, required this.animation});

  // Chemin de l'image animée dans assets/images/linky/presentation/.
  final String animation;

  // Proportions des animations : 540 × 590.
  static const _rapport = 540 / 590;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final hauteur = math.min(contraintes.maxHeight, contraintes.maxWidth / _rapport);
        return Center(child: ImageLinky.fichier(animation, taille: hauteur));
      },
    );
  }
}
