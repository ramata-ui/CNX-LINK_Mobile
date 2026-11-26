import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

// Ligne de liste du tableau de bord, façon Spotify : vignette arrondie à gauche,
// titre et sous-titre, élément à droite. Pas de trait entre les lignes, juste de l'air.
class LigneTableau extends StatelessWidget {
  const LigneTableau({
    super.key,
    required this.icone,
    required this.couleur,
    required this.titre,
    required this.sousTitre,
    this.droite,
    this.dessous,
    this.surAppui,
  });

  final IconData icone;
  final Color couleur;
  final String titre;
  final String sousTitre;

  // Pastille de statut ou moment (« il y a 2 h »).
  final Widget? droite;

  // Contenu sous le texte (barre d'avancement d'un projet).
  final Widget? dessous;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: surAppui,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            VignetteTableau(icone: icone, couleur: couleur),
            const SizedBox(width: 12),
            Expanded(
              child: _Textes(titre: titre, sousTitre: sousTitre, dessous: dessous),
            ),
            if (droite != null) ...[const SizedBox(width: 8), droite!],
          ],
        ),
      ),
    );
  }
}

class _Textes extends StatelessWidget {
  const _Textes({required this.titre, required this.sousTitre, this.dessous});

  final String titre;
  final String sousTitre;
  final Widget? dessous;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          titre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: CouleursCnx.texte,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          sousTitre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
        ),
        if (dessous != null) ...[const SizedBox(height: 8), dessous!],
      ],
    );
  }
}

// Carré arrondi teinté avec l'icône du module, comme une pochette d'album.
class VignetteTableau extends StatelessWidget {
  const VignetteTableau({super.key, required this.icone, required this.couleur});

  final IconData icone;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icone, size: 22, color: couleur),
    );
  }
}
