import 'package:flutter/material.dart';

import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/theme/couleurs.dart';
import '../modeles_documents.dart';
import 'apparence_document.dart';

// Détail d'un document par-dessus le dossier : nom, taille et type, dossier,
// catégorie, envoyé par et date, puis « Ouvrir » si le compte peut télécharger.
Future<void> ouvrirDetailDocument(
  BuildContext context, {
  required DocumentEspace document,
  required String dossier,
  required bool peutOuvrir,
  required VoidCallback surOuvrir,
}) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  builder: (contexte) => _FeuilleDocument(
    document: document,
    dossier: dossier,
    peutOuvrir: peutOuvrir,
    surOuvrir: () {
      Navigator.pop(contexte);
      surOuvrir();
    },
  ),
);

class _FeuilleDocument extends StatelessWidget {
  const _FeuilleDocument({
    required this.document,
    required this.dossier,
    required this.peutOuvrir,
    required this.surOuvrir,
  });

  final DocumentEspace document;
  final String dossier;
  final bool peutOuvrir;
  final VoidCallback surOuvrir;

  @override
  Widget build(BuildContext context) {
    final d = document;
    final lignes = <(String, String)>[
      ('Dossier', dossier),
      if (d.libelleCategorie != null) ('Catégorie', d.libelleCategorie!),
      if (d.epingle && d.libelleSource != null) ('Épinglé depuis', d.libelleSource!),
      if (d.envoyePar != null) ('Envoyé par', d.envoyePar!),
      if (d.envoyeLe != null)
        ('Le', '${FormatCnx.dateLongue(d.envoyeLe!)}, ${FormatCnx.heure(d.envoyeLe!)}'),
    ];
    final taille = [
      if (d.taille != null && d.taille! > 0) tailleDocument(d.taille!),
      if (d.extensionFichier.isNotEmpty) d.extensionFichier.toUpperCase(),
    ].join(' · ');

    return Container(
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Détail du document',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: CouleursCnx.texteSecondaire,
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Fermer',
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(backgroundColor: const Color(0xFFF4F6F5)),
                icon: const Icon(Icons.close_rounded, size: 20, color: CouleursCnx.texte),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(width: 58, height: 70, child: VignetteDocument(document: d)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.nomComplet,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                    ),
                    if (taille.isNotEmpty)
                      Text(
                        taille,
                        style: const TextStyle(fontSize: 14, color: CouleursCnx.texteSecondaire),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final (libelle, valeur) in lignes)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    libelle,
                    style: const TextStyle(fontSize: 14, color: CouleursCnx.texteSecondaire),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      valeur,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: peutOuvrir ? surOuvrir : null,
              style: FilledButton.styleFrom(
                backgroundColor: CouleursCnx.primaire,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 19),
              label: Text(peutOuvrir ? 'Ouvrir' : 'Ouverture non autorisée pour votre rôle'),
            ),
          ),
        ],
      ),
    );
  }
}
