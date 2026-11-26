import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

// Partie du tableau de bord façon Spotify : pas de cadre ni de trait,
// un titre en gras (avec « Voir tout » à droite) posé sur le fond, puis le contenu.
class SectionTableau extends StatelessWidget {
  const SectionTableau({super.key, required this.titre, required this.enfant, this.action});

  final String titre;
  final Widget enfant;

  // Lien à droite du titre (« Voir tout »).
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 40,
          child: Row(
            children: [
              Expanded(child: TitreSection(titre)),
              ?action,
            ],
          ),
        ),
        const SizedBox(height: 4),
        enfant,
      ],
    );
  }
}

// « Voir tout » à droite d'un titre de section.
class LienVoirTout extends StatelessWidget {
  const LienVoirTout({super.key, required this.surAppui});

  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: surAppui,
      style: TextButton.styleFrom(
        foregroundColor: CouleursCnx.texteSecondaire,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        textStyle: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      child: const Text('Voir tout'),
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
