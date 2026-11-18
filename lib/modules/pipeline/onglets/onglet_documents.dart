import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../composants/etats_affichage.dart';
import '../../../composants/messages.dart';
import '../../../noyau/api/resultat.dart';
import '../../../noyau/fichiers/drive.dart';
import '../../../noyau/fichiers/gestion_fichiers.dart';
import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/theme/couleurs.dart';
import '../depot_pipeline.dart';
import '../modeles_pipeline.dart';
import 'bloc_fiche.dart';

// Onglet « Documents Généraux » (ou « Documents » pour une offre), comme la vue
// Liste du site web : les documents de chaque rubrique du projet et ceux épinglés,
// du plus récent au plus ancien. Ouverture et dépôt selon les droits du compte.
class OngletDocuments extends ConsumerStatefulWidget {
  const OngletDocuments({
    super.key,
    required this.affaire,
    required this.peutTelecharger,
    required this.peutDeposer,
  });

  final AffairePipeline affaire;
  final bool peutTelecharger;
  final bool peutDeposer;

  @override
  ConsumerState<OngletDocuments> createState() => _OngletDocumentsState();
}

class _OngletDocumentsState extends ConsumerState<OngletDocuments> {
  String? _cleEnCours;
  bool _depotEnCours = false;

  static IconData _icone(String extension) => switch (extension) {
    'pdf' => Icons.picture_as_pdf_outlined,
    'jpg' || 'jpeg' || 'png' || 'gif' || 'webp' => Icons.image_outlined,
    'mp4' || 'mov' || 'webm' => Icons.movie_outlined,
    'xls' || 'xlsx' || 'csv' => Icons.table_chart_outlined,
    'ppt' || 'pptx' => Icons.slideshow_outlined,
    _ => Icons.description_outlined,
  };

  Future<void> _ouvrir(DocumentGeneral document) async {
    setState(() => _cleEnCours = document.cle);
    final resultat = await ref
        .read(gestionFichiersProvider)
        .ouvrir(adresses: adressesDocument(widget.affaire, document), nom: document.nom);
    if (!mounted) return;
    setState(() => _cleEnCours = null);
    if (resultat case Echec(:final erreur)) afficherMessage(context, erreur.message, erreur: true);
  }

  Future<void> _deposer() async {
    // Téléphone ou Drive CNX LINK ; un document du Drive est rattaché par son id.
    final choisis = await choisirPiecesJointes(context, ref);
    if (choisis == null || !mounted) return;
    final nombre = choisis.fichiers.length + choisis.idsDrive.length;
    setState(() => _depotEnCours = true);
    final resultat = await ref
        .read(depotPipelineProvider)
        .deposerDocuments(widget.affaire.id, choisis.fichiers, idsDrive: choisis.idsDrive);
    if (!mounted) return;
    setState(() => _depotEnCours = false);
    switch (resultat) {
      case Succes():
        afficherMessage(context, nombre > 1 ? '$nombre documents déposés.' : 'Document déposé.');
        ref.invalidate(affaireProvider(widget.affaire.id));
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final types = ref.watch(typesDocumentsProvider);

    return AffichageAsynchrone(
      valeur: types,
      surReessai: () => ref.invalidate(typesDocumentsProvider),
      contenu: (types) {
        final documents = [
          for (final type in types) ...widget.affaire.documentsDeRubrique(type.code, type.libelle),
          ...widget.affaire.documentsEpingles,
        ]..sort((a, b) => (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0)));

        return ListeOnglet(
          surRechargement: () => ref.refresh(affaireProvider(widget.affaire.id).future),
          enfants: [
            if (widget.peutDeposer)
              OutlinedButton.icon(
                onPressed: _depotEnCours ? null : _deposer,
                icon: _depotEnCours
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file_rounded),
                label: Text(_depotEnCours ? 'Dépôt en cours…' : 'Déposer un document'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: CouleursCnx.primaire,
                  backgroundColor: CouleursCnx.surface,
                  minimumSize: const Size.fromHeight(46),
                  side: const BorderSide(color: CouleursCnx.bordure),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            if (documents.isEmpty)
              const AffichageVide(
                titre: 'Aucun document',
                texte: 'Aucun document disponible pour le moment.',
              )
            else
              BlocFiche(
                intitule: '${documents.length} document${documents.length > 1 ? 's' : ''}',
                enfant: Column(
                  children: [
                    for (final document in documents)
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: widget.peutTelecharger && _cleEnCours == null
                            ? () => _ouvrir(document)
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F2F4),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  _icone(document.extension),
                                  size: 20,
                                  color: CouleursCnx.texteCorps,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      document.nom,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      [
                                        document.epingle
                                            ? 'Épinglé · ${document.rubrique}'
                                            : document.rubrique,
                                        if (document.date != null) FormatCnx.date(document.date),
                                        ?document.auteur,
                                      ].join(' · '),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: CouleursCnx.texteSecondaire,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (widget.peutTelecharger)
                                _cleEnCours == document.cle
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(
                                        Icons.download_rounded,
                                        size: 20,
                                        color: CouleursCnx.primaire,
                                      ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
