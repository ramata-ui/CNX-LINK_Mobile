import 'package:flutter/material.dart';

import 'os_squelette.dart';

// Formes de squelette, chacune à l'image du contenu qu'elle remplace.

// Ligne de liste : avatar rond, titre et sous-titre.
class LigneListeSquelette extends StatelessWidget {
  const LigneListeSquelette({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          OsSquelette.rond(taille: 42),
          SizedBox(width: 12),
          Expanded(child: LignesSquelette()),
        ],
      ),
    );
  }
}

// Carte : image en tête, titre et deux lignes de texte.
class CarteSquelette extends StatelessWidget {
  const CarteSquelette({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              OsSquelette.rond(taille: 36),
              SizedBox(width: 10),
              OsSquelette(largeur: 120, hauteur: 12),
            ],
          ),
          SizedBox(height: 12),
          OsSquelette(hauteur: 160, rayon: 14),
          SizedBox(height: 12),
          OsSquelette(largeur: 200, hauteur: 14),
          SizedBox(height: 10),
          LignesSquelette(),
        ],
      ),
    );
  }
}

// Fiche détaillée : bandeau, titre, puis des blocs de champs.
class FicheSquelette extends StatelessWidget {
  const FicheSquelette({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OsSquelette(hauteur: 140, rayon: 16),
          const SizedBox(height: 18),
          const OsSquelette(largeur: 220, hauteur: 18),
          const SizedBox(height: 10),
          const OsSquelette(largeur: 140, hauteur: 12),
          for (var i = 0; i < 4; i++) ...[
            const SizedBox(height: 22),
            const OsSquelette(largeur: 90, hauteur: 10),
            const SizedBox(height: 10),
            const LignesSquelette(),
          ],
        ],
      ),
    );
  }
}

// Conversation : bulles alternées à gauche et à droite.
class ConversationSquelette extends StatelessWidget {
  const ConversationSquelette({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (var i = 0; i < 6; i++)
            Align(
              alignment: i.isEven ? Alignment.centerLeft : Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: OsSquelette(largeur: i % 3 == 0 ? 220 : 160, hauteur: 46, rayon: 16),
              ),
            ),
        ],
      ),
    );
  }
}

// Tableau de bord : quatre tuiles de chiffres, puis deux graphiques.
class TableauDeBordSquelette extends StatelessWidget {
  const TableauDeBordSquelette({super.key});

  @override
  Widget build(BuildContext context) {
    const tuile = Expanded(child: OsSquelette(hauteur: 86, rayon: 14));
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          Row(children: [tuile, SizedBox(width: 12), tuile]),
          SizedBox(height: 12),
          Row(children: [tuile, SizedBox(width: 12), tuile]),
          SizedBox(height: 18),
          OsSquelette(hauteur: 190, rayon: 16),
          SizedBox(height: 18),
          OsSquelette(hauteur: 190, rayon: 16),
        ],
      ),
    );
  }
}

// Page de texte : titre puis paragraphes.
class TexteSquelette extends StatelessWidget {
  const TexteSquelette({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OsSquelette(largeur: 240, hauteur: 20),
          for (var i = 0; i < 5; i++) ...[
            const SizedBox(height: 20),
            const LignesSquelette(nombre: 4),
          ],
        ],
      ),
    );
  }
}
