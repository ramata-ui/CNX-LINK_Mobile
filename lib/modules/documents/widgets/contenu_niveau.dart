import 'package:flutter/material.dart';

import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/theme/couleurs.dart';
import '../modeles_documents.dart';
import 'apparence_document.dart';
import 'chemise_dossier.dart';

// Un sous-dossier d'un niveau (élément du pipeline, catégorie, dossier du serveur).
class DossierNiveau {
  const DossierNiveau({
    required this.titre,
    required this.details,
    required this.surAppui,
    this.teinte = TeinteChemise.verte,
  });

  final String titre;
  final String details;
  final VoidCallback surAppui;
  final TeinteChemise teinte;
}

// Contenu d'un niveau : les dossiers puis les documents, en grille de trois
// (chemises et feuilles) ou en liste (lignes avec flèche ou sigle).
class ContenuNiveau extends StatelessWidget {
  const ContenuNiveau({
    super.key,
    required this.dossiers,
    required this.documents,
    required this.enGrille,
    required this.surDocument,
    required this.surRechargement,
  });

  final List<DossierNiveau> dossiers;
  final List<DocumentEspace> documents;
  final bool enGrille;
  final ValueChanged<DocumentEspace> surDocument;
  final Future<void> Function() surRechargement;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: CouleursCnx.primaire,
      onRefresh: surRechargement,
      child: enGrille ? _grille() : _liste(),
    );
  }

  Widget _grille() {
    final total = dossiers.length + documents.length;
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 96),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 16,
        crossAxisSpacing: 12,
        childAspectRatio: 0.78,
      ),
      itemCount: total,
      itemBuilder: (_, i) {
        if (i < dossiers.length) {
          final d = dossiers[i];
          return _CaseGrille(
            titre: d.titre,
            details: d.details,
            surAppui: d.surAppui,
            visuel: ChemiseDossier(
              titre: d.titre,
              details: d.details,
              surAppui: d.surAppui,
              teinte: d.teinte,
              feuilles: 1,
              avecTexte: false,
            ),
          );
        }
        final document = documents[i - dossiers.length];
        return _CaseGrille(
          titre: document.nomComplet,
          details: _detailsCourts(document),
          surAppui: () => surDocument(document),
          visuel: VignetteDocument(document: document),
        );
      },
    );
  }

  Widget _liste() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 96),
      children: [
        for (final d in dossiers)
          _LigneListe(
            visuel: SizedBox(
              width: 44,
              height: 36,
              child: ChemiseDossier(
                titre: d.titre,
                details: d.details,
                surAppui: d.surAppui,
                teinte: d.teinte,
                feuilles: 0,
                avecTexte: false,
              ),
            ),
            titre: d.titre,
            details: d.details,
            surAppui: d.surAppui,
            fin: const Icon(Icons.chevron_right_rounded, color: Color(0xFF9AA3B2)),
          ),
        for (final document in documents)
          _LigneListe(
            visuel: SigleDocument(document: document),
            titre: document.nomComplet,
            details: _detailsLongs(document),
            surAppui: () => surDocument(document),
            fin: const Icon(Icons.more_horiz_rounded, color: CouleursCnx.texteSecondaire),
          ),
      ],
    );
  }

  // « 2,4 Mo · PDF » sous une vignette.
  static String _detailsCourts(DocumentEspace d) => [
    if (d.taille != null && d.taille! > 0) tailleDocument(d.taille!),
    if (d.extensionFichier.isNotEmpty) d.extensionFichier.toUpperCase(),
  ].join(' · ');

  // « 2,4 Mo · Awa Ndiaye · 1 déc. » dans la liste.
  static String _detailsLongs(DocumentEspace d) => [
    if (d.taille != null && d.taille! > 0) tailleDocument(d.taille!),
    if (d.epingle && d.libelleSource != null) 'Épinglé · ${d.libelleSource}',
    ?d.envoyePar,
    if (d.envoyeLe != null) FormatCnx.jourMois(d.envoyeLe!),
  ].join(' · ');
}

class _CaseGrille extends StatelessWidget {
  const _CaseGrille({
    required this.visuel,
    required this.titre,
    required this.details,
    required this.surAppui,
  });

  final Widget visuel;
  final String titre;
  final String details;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: surAppui,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SizedBox(width: double.infinity, child: visuel),
          ),
          const SizedBox(height: 6),
          Text(
            titre,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          Text(
            details,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
          ),
        ],
      ),
    );
  }
}

class _LigneListe extends StatelessWidget {
  const _LigneListe({
    required this.visuel,
    required this.titre,
    required this.details,
    required this.surAppui,
    required this.fin,
  });

  final Widget visuel;
  final String titre;
  final String details;
  final VoidCallback surAppui;
  final Widget fin;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: surAppui,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFEEF0F3))),
        ),
        child: Row(
          children: [
            visuel,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                  if (details.isNotEmpty)
                    Text(
                      details,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            fin,
          ],
        ),
      ),
    );
  }
}
