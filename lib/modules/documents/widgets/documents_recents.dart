import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../composants/messages.dart';
import '../../../noyau/api/resultat.dart';
import '../../../noyau/configuration/environnement.dart';
import '../../../noyau/fichiers/drive.dart';
import '../../../noyau/fichiers/gestion_fichiers.dart';
import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/theme/couleurs.dart';
import 'apparence_document.dart';

// « Récents » sous les chemises : les derniers documents que le compte peut
// lire, de la même source que le Drive de l'appli (GET /documents et
// /user-media, du plus récent au plus ancien). Rien tant que la liste n'est pas
// prête ; caché si elle est vide ou en erreur.
class DocumentsRecents extends ConsumerWidget {
  const DocumentsRecents({super.key, required this.peutOuvrir});

  final bool peutOuvrir;

  static const _nombre = 3;

  // Même adresse que la copie du Drive : la route de téléchargement si le
  // document a un id, sinon la pièce d'une requête ou le fichier stocké.
  static String _adresse(DocumentDrive d) => d.idDocument != null
      ? '/documents/${d.idDocument}/download'
      : d.source == SourceDrive.requete
      ? '/requests/attachment/${d.nomStocke}'
      : Environnement.urlFichier(d.url ?? '');

  Future<void> _ouvrir(BuildContext context, WidgetRef ref, DocumentDrive document) async {
    afficherMessage(context, 'Ouverture de « ${document.nom} »…');
    final resultat = await ref
        .read(gestionFichiersProvider)
        .ouvrir(adresses: [_adresse(document)], nom: document.nom);
    if (!context.mounted) return;
    if (resultat case Echec(:final erreur)) afficherMessage(context, erreur.message, erreur: true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recents = (ref.watch(documentsDriveProvider).value ?? const []).take(_nombre).toList();
    if (recents.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 22, bottom: 10),
          child: Text('Récents', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        ),
        for (final document in recents)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _LigneRecent(
              document: document,
              surAppui: peutOuvrir ? () => _ouvrir(context, ref, document) : null,
            ),
          ),
      ],
    );
  }
}

class _LigneRecent extends StatelessWidget {
  const _LigneRecent({required this.document, required this.surAppui});

  final DocumentDrive document;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (document.taille != null && document.taille! > 0) tailleDocument(document.taille!),
      ?document.origine,
      if (document.date != null) FormatCnx.depuis(document.date!),
    ].join(' · ');
    return Material(
      color: CouleursCnx.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: surAppui,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SigleDocument.extension(extension: document.extension),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      document.nom,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                    ),
                    if (details.isNotEmpty)
                      Text(
                        details,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
                      ),
                  ],
                ),
              ),
              if (surAppui != null)
                const Icon(Icons.open_in_new_rounded, size: 18, color: CouleursCnx.texteSecondaire),
            ],
          ),
        ),
      ),
    );
  }
}
