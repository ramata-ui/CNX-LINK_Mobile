import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

// En-tête d'un dossier ouvert : retour, chemin (« Mes documents › Projets »),
// titre, nombre d'éléments, puis le tri et le choix grille / liste.
class EnteteNiveau extends StatelessWidget {
  const EnteteNiveau({
    super.key,
    required this.chemin,
    required this.titre,
    required this.compte,
    required this.enGrille,
    required this.triParDate,
    required this.surRetour,
    required this.surEtape,
    required this.surGrille,
    required this.surTri,
  });

  // Étapes au-dessus du dossier ouvert ; toucher l'une y revient.
  final List<String> chemin;
  final String titre;
  final String compte;
  final bool enGrille;
  final bool triParDate;
  final VoidCallback surRetour;
  final ValueChanged<int> surEtape;
  final ValueChanged<bool> surGrille;
  final VoidCallback surTri;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: const Color(0xFFEEF0F3),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Retour',
              onPressed: surRetour,
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 19,
                color: CouleursCnx.texte,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Chemin(etapes: chemin, surEtape: surEtape),
                Text(
                  titre,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.15),
                ),
                if (compte.isNotEmpty)
                  Text(
                    compte,
                    style: const TextStyle(fontSize: 14, color: CouleursCnx.texteSecondaire),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              TextButton.icon(
                onPressed: surTri,
                style: TextButton.styleFrom(
                  foregroundColor: CouleursCnx.texteSecondaire,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.swap_vert_rounded, size: 18, color: CouleursCnx.texte),
                label: Text.rich(
                  TextSpan(
                    text: 'Trier par ',
                    children: [
                      TextSpan(
                        text: triParDate ? 'Date' : 'Nom',
                        style: const TextStyle(
                          color: CouleursCnx.texte,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              const Spacer(),
              _Bascule(
                icone: Icons.grid_view_rounded,
                libelle: 'Afficher en grille',
                active: enGrille,
                surAppui: () => surGrille(true),
              ),
              const SizedBox(width: 8),
              _Bascule(
                icone: Icons.view_list_rounded,
                libelle: 'Afficher en liste',
                active: !enGrille,
                surAppui: () => surGrille(false),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// « Mes documents › Projets », chaque étape cliquable.
class _Chemin extends StatelessWidget {
  const _Chemin({required this.etapes, required this.surEtape});

  final List<String> etapes;
  final ValueChanged<int> surEtape;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true,
      child: Row(
        children: [
          for (final (index, etape) in etapes.indexed) ...[
            if (index > 0)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '›',
                  style: TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                ),
              ),
            GestureDetector(
              onTap: () => surEtape(index),
              child: Text(
                etape,
                style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Bascule extends StatelessWidget {
  const _Bascule({
    required this.icone,
    required this.libelle,
    required this.active,
    required this.surAppui,
  });

  final IconData icone;
  final String libelle;
  final bool active;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: libelle,
      child: Material(
        color: active ? CouleursCnx.primaireClair : const Color(0xFFF4F6F5),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: surAppui,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icone,
              size: 20,
              color: active ? CouleursCnx.primaire : CouleursCnx.texteSecondaire,
            ),
          ),
        ),
      ),
    );
  }
}
