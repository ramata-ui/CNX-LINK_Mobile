import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../composants/etats_affichage.dart';
import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/theme/couleurs.dart';
import '../depot_pipeline.dart';
import '../modeles_pipeline.dart';
import 'bloc_fiche.dart';

// Onglet « Documents Généraux » (ou « Documents » pour une offre) : documents
// rattachés à l'affaire. L'ouverture des fichiers arrive avec le module Documents.
class OngletDocuments extends ConsumerWidget {
  const OngletDocuments({super.key, required this.idProjet});

  final int idProjet;

  static IconData _icone(String? extension) => switch (extension?.toLowerCase()) {
        'pdf' => Icons.picture_as_pdf_outlined,
        'jpg' || 'jpeg' || 'png' || 'gif' || 'webp' => Icons.image_outlined,
        'mp4' || 'mov' || 'webm' => Icons.movie_outlined,
        'xls' || 'xlsx' || 'csv' => Icons.table_chart_outlined,
        'ppt' || 'pptx' => Icons.slideshow_outlined,
        _ => Icons.description_outlined,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentsProjetProvider(idProjet));

    return AffichageAsynchrone(
      valeur: documents,
      surReessai: () => ref.invalidate(documentsProjetProvider(idProjet)),
      contenu: (documents) => ListeOnglet(
        surRechargement: () => ref.refresh(documentsProjetProvider(idProjet).future),
        enfants: documents.isEmpty
            ? [const AffichageVide(titre: 'Aucun document', texte: 'Aucun document disponible pour le moment.')]
            : [
                BlocFiche(
                  intitule: '${documents.length} document${documents.length > 1 ? 's' : ''}',
                  enfant: Column(
                    children: [
                      for (final DocumentProjet document in documents)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(color: const Color(0xFFF1F2F4), borderRadius: BorderRadius.circular(10)),
                                child: Icon(_icone(document.extension), size: 20, color: CouleursCnx.texteCorps),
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
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                    ),
                                    if (document.creeLe != null)
                                      Text(
                                        'Ajouté le ${FormatCnx.date(document.creeLe)}',
                                        style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
      ),
    );
  }
}
