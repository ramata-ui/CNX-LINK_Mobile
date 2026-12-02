import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../pipeline/depot_pipeline.dart';
import '../pipeline/modeles_pipeline.dart';
import '../pipeline/regles_pipeline.dart';
import 'depot_documents.dart';
import 'modeles_documents.dart';
import 'regles_documents.dart';

// Élément du pipeline dans l'espace documentaire, avec son nombre de documents.
class ElementPipeline {
  const ElementPipeline({required this.id, required this.nom, required this.nombre});

  final int id;
  final String nom;
  final int nombre;
}

// Éléments du pipeline par étape : ceux de l'arbre (avec leur nombre de
// documents) et ceux encore sans document ; d'abord ceux qui en ont, puis par nom.
final elementsParEtapeProvider =
    FutureProvider.autoDispose<Map<EtapePipeline, List<ElementPipeline>>>((ref) async {
      final affaires = await ref.watch(affairesProvider.future);
      final pipeline = await ref.watch(noeudDocumentsProvider('module:pipeline').future);
      final parId = {for (final affaire in affaires) affaire.id: affaire};
      final nombres = <int, int>{};
      for (final dossier in pipeline.dossiers) {
        final id = int.tryParse(RegExp(r'^project:(\d+)$').firstMatch(dossier.cle)?.group(1) ?? '');
        if (id != null) nombres[id] = dossier.nombre;
      }
      final parEtape = <EtapePipeline, List<ElementPipeline>>{};
      for (final id in {...nombres.keys, ...parId.keys}) {
        final AffairePipeline? affaire = parId[id];
        final etape = affaire == null ? EtapePipeline.projet : etapeDe(affaire);
        final libelle =
            affaire?.nom ?? pipeline.dossiers.firstWhere((d) => d.cle == 'project:$id').libelle;
        (parEtape[etape] ??= []).add(
          ElementPipeline(id: id, nom: libelle, nombre: nombres[id] ?? 0),
        );
      }
      for (final liste in parEtape.values) {
        liste.sort((a, b) {
          final avecDocuments = (b.nombre > 0 ? 1 : 0) - (a.nombre > 0 ? 1 : 0);
          return avecDocuments != 0
              ? avecDocuments
              : a.nom.toLowerCase().compareTo(b.nom.toLowerCase());
        });
      }
      return parEtape;
    });

// Documents d'un élément regroupés par catégorie.
final groupesElementProvider = FutureProvider.autoDispose
    .family<List<GroupeCategorie>, ({int id, bool avecPhases})>((ref, cle) async {
      final documents = await ref.watch(documentsElementProvider(cle).future);
      final categories = await ref.watch(categoriesDocumentsProvider.future);
      return grouperParCategorie(documents, categories);
    });
