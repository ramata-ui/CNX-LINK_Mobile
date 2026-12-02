import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../calculs_tableau_de_bord.dart';
import 'section_tableau.dart';

// Répartition en barres pastel (« Requêtes par statut », « Documents par
// catégorie ») : une ligne par tranche, la plus grande remplit la largeur.
class BarresRepartition extends StatelessWidget {
  const BarresRepartition({
    super.key,
    required this.titre,
    required this.tranches,
    required this.texteVide,
  });

  final String titre;
  final List<Tranche> tranches;
  final String texteVide;

  @override
  Widget build(BuildContext context) {
    final maximum = tranches.fold<int>(0, (m, t) => t.valeur > m ? t.valeur : m);
    return SectionTableau(
      titre: titre,
      enfant: maximum == 0
          ? TexteVide(texteVide)
          : Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 10),
              child: Column(
                spacing: 10,
                children: [
                  for (final tranche in tranches)
                    _LigneBarre(tranche: tranche, part: tranche.valeur / maximum),
                ],
              ),
            ),
    );
  }
}

class _LigneBarre extends StatelessWidget {
  const _LigneBarre({required this.tranche, required this.part});

  final Tranche tranche;
  final double part;

  @override
  Widget build(BuildContext context) {
    final texte = Color.lerp(tranche.couleur, Colors.black, 0.35)!;
    return Semantics(
      label: '${tranche.libelle} : ${tranche.valeur}',
      excludeSemantics: true,
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              tranche.libelle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, contraintes) => Container(
                height: 34,
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F7F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Container(
                  width: (contraintes.maxWidth * part).clamp(36, contraintes.maxWidth),
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: tranche.couleur.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${tranche.valeur}',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: texte),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
