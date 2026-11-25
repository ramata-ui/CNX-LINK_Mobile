import 'package:flutter/material.dart';

// Bloc gris d'un squelette : une ligne de texte, une image, un avatar.
// Sans largeur, il prend toute la place disponible.
class OsSquelette extends StatelessWidget {
  const OsSquelette({super.key, this.largeur, required this.hauteur, this.rayon = 6});

  // Avatar rond.
  const OsSquelette.rond({super.key, required double taille})
    : largeur = taille,
      hauteur = taille,
      rayon = taille / 2;

  final double? largeur;
  final double hauteur;
  final double rayon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: largeur ?? double.infinity,
      height: hauteur,
      decoration: BoxDecoration(
        color: const Color(0xFFE9ECEF),
        borderRadius: BorderRadius.circular(rayon),
      ),
    );
  }
}

// Petit paragraphe : plusieurs lignes, la dernière plus courte.
class LignesSquelette extends StatelessWidget {
  const LignesSquelette({super.key, this.nombre = 2, this.hauteur = 11});

  final int nombre;
  final double hauteur;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < nombre; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          FractionallySizedBox(
            widthFactor: i == nombre - 1 ? 0.6 : 1,
            child: OsSquelette(hauteur: hauteur),
          ),
        ],
      ],
    );
  }
}
