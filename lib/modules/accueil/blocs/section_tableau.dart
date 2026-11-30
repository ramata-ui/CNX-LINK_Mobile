import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

// Partie du tableau de bord : pas de cadre, un titre en gras posé sur le fond
// (avec « Voir tout » à droite si besoin), puis le contenu.
class SectionTableau extends StatelessWidget {
  const SectionTableau({super.key, required this.titre, required this.enfant, this.action});

  final String titre;
  final Widget enfant;

  // Petit lien à droite du titre (« Voir tout »).
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: TitreSection(titre)),
            ?action,
          ],
        ),
        const SizedBox(height: 4),
        enfant,
      ],
    );
  }
}

// « Voir tout › » : petit lien vert à droite d'un titre de section.
class LienVoirTout extends StatelessWidget {
  const LienVoirTout({super.key, required this.surAppui});

  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: surAppui,
      style: TextButton.styleFrom(
        foregroundColor: CouleursCnx.primaire,
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.only(left: 8),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [Text('Voir tout'), Icon(Icons.chevron_right_rounded, size: 18)],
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
      texte,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: CouleursCnx.texte),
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
