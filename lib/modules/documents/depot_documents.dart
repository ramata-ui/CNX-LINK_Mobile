import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fournisseurs_noyau.dart';
import 'modeles_documents.dart';

// Appels à l'API du module Documents, mêmes routes que le site web côté client
// (consultation seule) : GET /my-document-spaces/nodes(?parent=).
class DepotDocuments {
  const DepotDocuments(this._dio);

  final Dio _dio;

  // Nombre maximal de nœuds lus pour un élément, comme le site web.
  static const _nombreMaxNoeuds = 150;

  // Contenu d'un nœud ; sans parent : la racine de l'espace (les modules).
  // Un nœud vide ou invisible (404) donne un contenu vide, pas une erreur.
  Future<NoeudEspace> _lireNoeud(String? parent) async {
    try {
      final reponse = await _dio.get<dynamic>(
        '/my-document-spaces/nodes',
        queryParameters: {'parent': ?parent},
      );
      return NoeudEspace.depuisJson(reponse.data);
    } on DioException catch (erreur) {
      if (erreur.response?.statusCode == 404) return NoeudEspace.vide;
      rethrow;
    }
  }

  Future<Resultat<NoeudEspace>> noeud(String? parent) => appelerApi(() => _lireNoeud(parent));

  // Compte les documents réellement affectés aux espaces visibles du compte,
  // comme les nombres affichés à la racine du module Documents.
  Future<Resultat<int>> nombreDocumentsAssocies({
    required Set<String> modules,
    required bool avecPipeline,
  }) => appelerApi(() async {
    var nombre = 0;
    if (modules.isNotEmpty) {
      final racine = await _lireNoeud(null);
      nombre += racine.dossiers
          .where((dossier) => modules.contains(dossier.cle))
          .fold(0, (total, dossier) => total + dossier.nombre);
    }
    if (avecPipeline) {
      final pipeline = await _lireNoeud('module:pipeline');
      nombre += pipeline.dossiers.fold(0, (total, dossier) => total + dossier.nombre);
    }
    return nombre;
  });

  // GET /document-categories : catalogue des catégories, dans leur ordre.
  Future<Resultat<List<CategorieDocument>>> categories() => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/document-categories');
    final corps = reponse.data;
    final liste = corps is Map ? corps['data'] : corps;
    return liste is List
        ? liste
              .whereType<Map>()
              .map((c) => CategorieDocument.depuisJson(Map<String, dynamic>.from(c)))
              .toList()
        : const <CategorieDocument>[];
  });

  // Tous les documents d'un élément du pipeline : documents du projet, phases
  // (puis sprints et tâches) si le compte y a droit, dossiers du projet.
  // Un document présent à deux endroits n'est gardé qu'une fois.
  // Côté client, jamais les documents d'une phase interne.
  Future<Resultat<List<DocumentEspace>>> documentsElement(
    int idProjet, {
    required bool avecPhases,
  }) => appelerApi(() async {
    final ignorees = avecPhases ? await _phasesInternes(idProjet) : const <String>{};
    final file = <({String cle, String origine})>[
      (cle: 'project:$idProjet:general', origine: 'Documents du projet'),
      if (avecPhases) (cle: 'project:$idProjet:phases', origine: ''),
      (cle: 'project:$idProjet:folders', origine: 'Dossiers du projet'),
    ];
    final vus = <String>{};
    final parId = <int, DocumentEspace>{};
    var lus = 0;
    while (file.isNotEmpty && lus < _nombreMaxNoeuds) {
      final lot = file.take(6).where((n) => vus.add(n.cle)).toList();
      file.removeRange(0, file.length < 6 ? file.length : 6);
      lus += lot.length;
      final contenus = await Future.wait(lot.map((n) => _lireNoeud(n.cle)));
      for (final (index, contenu) in contenus.indexed) {
        final noeud = lot[index];
        for (final document in contenu.documents) {
          parId.putIfAbsent(
            document.id,
            () => document.avecOrigine(
              noeud.origine.isNotEmpty ? noeud.origine : contenu.libelle ?? '',
            ),
          );
        }
        for (final dossier in contenu.dossiers) {
          if (ignorees.contains(dossier.cle)) continue;
          // Dossiers du projet : leur nom ; phases : « Phase 1 › Sprint 2 ».
          final origine = noeud.cle.endsWith(':folders') || noeud.origine.isEmpty
              ? dossier.libelle
              : '${noeud.origine} › ${dossier.libelle}';
          file.add((cle: dossier.cle, origine: origine));
        }
      }
    }
    return parId.values.toList()..sort(comparerDocuments);
  });

  // Clés des phases internes (« phase:12 ») ; si les phases ne se lisent pas, aucune n'est ignorée.
  Future<Set<String>> _phasesInternes(int idProjet) async {
    try {
      final reponse = await _dio.get<dynamic>('/projects/$idProjet/phases');
      final corps = reponse.data;
      final liste = corps is Map ? corps['data'] : corps;
      if (liste is! List) return const {};
      return {
        for (final phase in liste.whereType<Map>())
          if (phase['visibility'] == 'internal') 'phase:${phase['id']}',
      };
    } on DioException {
      return const {};
    }
  }
}

final depotDocumentsProvider = Provider<DepotDocuments>(
  (ref) => DepotDocuments(ref.read(dioProvider)),
);

// Clé vide : racine de l'espace client.
final noeudDocumentsProvider = FutureProvider.autoDispose.family<NoeudEspace, String>((
  ref,
  cle,
) async {
  return (await ref.read(depotDocumentsProvider).noeud(cle.isEmpty ? null : cle)).deballer();
});

final categoriesDocumentsProvider = FutureProvider<List<CategorieDocument>>((ref) async {
  final resultat = await ref.read(depotDocumentsProvider).categories();
  // Sans catalogue, les documents restent rangés avec le nom de catégorie joint par le serveur.
  return switch (resultat) {
    Succes(:final donnee) => donnee,
    Echec() => const <CategorieDocument>[],
  };
});

final documentsElementProvider = FutureProvider.autoDispose
    .family<List<DocumentEspace>, ({int id, bool avecPhases})>((ref, cle) async {
      return (await ref
              .read(depotDocumentsProvider)
              .documentsElement(cle.id, avecPhases: cle.avecPhases))
          .deballer();
    });
