import 'package:flutter/material.dart';

import '../../../composants/etats_affichage.dart';
import '../modeles_cnx_brand.dart';
import 'carte_document.dart';

// Bibliothèque complète : chargement, erreur, liste vide, ou une carte par
// ligne suivie de « Charger plus » tant qu'il reste des pages.
class BibliothequeBrand extends StatelessWidget {
  const BibliothequeBrand({
    super.key,
    required this.documents,
    required this.chargement,
    required this.chargementSuite,
    required this.resteDesPages,
    required this.filtreActif,
    required this.surAppui,
    required this.surSuite,
    required this.surReessai,
    this.erreur,
  });

  final List<DocumentBrand> documents;
  final bool chargement;
  final bool chargementSuite;
  final bool resteDesPages;
  final bool filtreActif;
  final String? erreur;
  final ValueChanged<DocumentBrand> surAppui;
  final VoidCallback surSuite;
  final VoidCallback surReessai;

  @override
  Widget build(BuildContext context) {
    if (chargement) {
      return const Squelette(forme: FormeSquelette.cartes);
    }
    if (erreur case final message?) {
      return SizedBox(
        height: 260,
        child: AffichageErreur(message: message, surReessai: surReessai),
      );
    }
    if (documents.isEmpty) {
      return SizedBox(
        height: 240,
        child: AffichageVide(
          icone: Icons.image_search_rounded,
          titre: 'Aucun document',
          texte: filtreActif
              ? 'Aucun document ne correspond à ces critères.'
              : "Aucun document disponible pour l'instant.",
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.86,
          children: [
            for (final document in documents)
              CarteDocument(document: document, surAppui: () => surAppui(document)),
          ],
        ),
        const SizedBox(height: 8),
        if (resteDesPages) _BoutonSuite(enCours: chargementSuite, surAppui: surSuite),
      ],
    );
  }
}

class _BoutonSuite extends StatelessWidget {
  const _BoutonSuite({required this.enCours, required this.surAppui});

  final bool enCours;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: enCours
          ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())
          : TextButton.icon(
              onPressed: surAppui,
              icon: const Icon(Icons.expand_more_rounded),
              label: const Text('Charger plus'),
            ),
    );
  }
}
