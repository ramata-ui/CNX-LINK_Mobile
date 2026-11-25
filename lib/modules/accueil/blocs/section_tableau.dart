import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

// Bloc blanc arrondi du tableau de bord, avec son titre en petites capitales.
class SectionTableau extends StatelessWidget {
  const SectionTableau({
    super.key,
    required this.titre,
    required this.enfant,
    this.action,
    this.avecMarge = true,
  });

  final String titre;
  final Widget enfant;

  // Lien à droite du titre (« Voir tout »).
  final Widget? action;

  // Faux pour les listes qui gèrent elles-mêmes leurs marges et séparateurs.
  final bool avecMarge;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDEFF2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              action == null ? 16 : 6,
              action == null ? 16 : 4,
              avecMarge ? 12 : 6,
            ),
            child: Row(
              children: [
                Expanded(child: TitreSection(titre)),
                ?action,
              ],
            ),
          ),
          avecMarge
              ? Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: enfant)
              : enfant,
        ],
      ),
    );
  }
}

class TitreSection extends StatelessWidget {
  const TitreSection(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Text(
      texte.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: Color(0xFF4B5563),
      ),
    );
  }
}

// Message discret quand un bloc n'a rien à montrer.
class TexteVide extends StatelessWidget {
  const TexteVide(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        texte,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
      ),
    );
  }
}
