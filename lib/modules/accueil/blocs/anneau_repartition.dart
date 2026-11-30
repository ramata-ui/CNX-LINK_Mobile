import 'dart:math';

import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../calculs_tableau_de_bord.dart';
import 'section_tableau.dart';

// Anneau de répartition avec sa légende (« Requêtes par statut », « Documents par catégorie »).
class AnneauRepartition extends StatelessWidget {
  const AnneauRepartition({
    super.key,
    required this.titre,
    required this.tranches,
    required this.unite,
    required this.texteVide,
  });

  final String titre;
  final List<Tranche> tranches;

  // « requêtes », « documents » : affiché sous le total.
  final String unite;
  final String texteVide;

  @override
  Widget build(BuildContext context) {
    final total = tranches.fold<int>(0, (somme, t) => somme + t.valeur);

    return SectionTableau(
      titre: titre,
      enfant: Row(
        children: [
          SizedBox(
            width: 116,
            height: 116,
            child: CustomPaint(
              painter: _PeintreAnneau(tranches: tranches, total: total),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$total',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      unite,
                      style: const TextStyle(fontSize: 10, color: CouleursCnx.texteSecondaire),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: total == 0
                ? Text(
                    texteVide,
                    style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                  )
                : Column(
                    children: [
                      for (final tranche in tranches)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: tranche.couleur,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(tranche.libelle, style: const TextStyle(fontSize: 13)),
                              ),
                              Text(
                                '${(tranche.valeur * 100 / total).round()} %',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// Arcs de 16 px d'épaisseur, séparés par un petit espace, en partant du haut.
class _PeintreAnneau extends CustomPainter {
  _PeintreAnneau({required this.tranches, required this.total});

  final List<Tranche> tranches;
  final int total;

  @override
  void paint(Canvas canvas, Size taille) {
    const epaisseur = 16.0;
    final rayon = taille.shortestSide / 2 - epaisseur / 2;
    final rect = Rect.fromCircle(center: taille.center(Offset.zero), radius: rayon);
    final pinceau = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = epaisseur;

    if (total == 0) {
      canvas.drawCircle(rect.center, rayon, pinceau..color = const Color(0xFFEEF0F2));
      return;
    }

    final visibles = tranches.where((t) => t.valeur > 0).toList();
    final espace = visibles.length > 1 ? 2 / rayon : 0.0;
    var depart = -pi / 2;
    for (final tranche in visibles) {
      final angle = tranche.valeur / total * 2 * pi;
      canvas.drawArc(
        rect,
        depart + espace / 2,
        max(angle - espace, 0.001),
        false,
        pinceau..color = tranche.couleur,
      );
      depart += angle;
    }
  }

  @override
  bool shouldRepaint(_PeintreAnneau ancien) => ancien.tranches != tranches || ancien.total != total;
}
