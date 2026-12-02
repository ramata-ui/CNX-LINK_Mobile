import 'package:flutter/material.dart';

import '../../../composants/squelette/os_squelette.dart';
import '../../../composants/squelette/scintillement.dart';

// Squelettes de l'onglet Documents, à la forme de ce qui arrive : les grandes
// chemises et les récents à la racine, la grille ou la liste dans un dossier.
class _Cadre extends StatelessWidget {
  const _Cadre({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement en cours',
      child: ClipRect(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Scintillement(child: child),
        ),
      ),
    );
  }
}

// Racine : titre, quatre chemises en deux colonnes, trois lignes de récents.
class SqueletteRacineDocuments extends StatelessWidget {
  const SqueletteRacineDocuments({super.key});

  @override
  Widget build(BuildContext context) {
    return _Cadre(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const OsSquelette(largeur: 170, hauteur: 22),
            const SizedBox(height: 8),
            const OsSquelette(largeur: 120, hauteur: 12),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 170 / 136,
              children: List.filled(4, const OsSquelette(hauteur: 136, rayon: 14)),
            ),
            const SizedBox(height: 24),
            const OsSquelette(largeur: 90, hauteur: 16),
            const SizedBox(height: 12),
            for (var i = 0; i < 3; i++) const _LigneDocument(fond: true),
          ],
        ),
      ),
    );
  }
}

// Dossier ouvert : trois colonnes de cases, ou des lignes, selon l'affichage choisi.
class SqueletteNiveauDocuments extends StatelessWidget {
  const SqueletteNiveauDocuments({super.key, required this.enGrille});

  final bool enGrille;

  @override
  Widget build(BuildContext context) {
    return _Cadre(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
        child: enGrille
            ? GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 12,
                childAspectRatio: 0.78,
                children: List.filled(9, const _Case()),
              )
            : Column(children: List.filled(8, const _LigneDocument())),
      ),
    );
  }
}

class _Case extends StatelessWidget {
  const _Case();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: OsSquelette(hauteur: double.infinity, rayon: 12)),
        SizedBox(height: 8),
        OsSquelette(hauteur: 12),
        SizedBox(height: 6),
        OsSquelette(largeur: 56, hauteur: 10),
      ],
    );
  }
}

class _LigneDocument extends StatelessWidget {
  const _LigneDocument({this.fond = false});

  // Ligne posée dans une carte blanche (récents) plutôt que séparée par un trait.
  final bool fond;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: fond ? 10 : 0),
      padding: EdgeInsets.symmetric(horizontal: fond ? 12 : 0, vertical: 12),
      decoration: BoxDecoration(
        color: fond ? Colors.white : null,
        borderRadius: fond ? BorderRadius.circular(18) : null,
        border: fond ? null : const Border(bottom: BorderSide(color: Color(0xFFEEF0F3))),
      ),
      child: const Row(
        children: [
          OsSquelette(largeur: 44, hauteur: 44, rayon: 12),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OsSquelette(hauteur: 13),
                SizedBox(height: 8),
                FractionallySizedBox(widthFactor: 0.55, child: OsSquelette(hauteur: 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
