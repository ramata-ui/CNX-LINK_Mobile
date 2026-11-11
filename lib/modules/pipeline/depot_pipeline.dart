import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/configuration/environnement.dart';
import '../../noyau/fichiers/gestion_fichiers.dart';
import '../../noyau/format/texte_html.dart';
import '../../noyau/fournisseurs_noyau.dart';
import 'modeles_pipeline.dart';
import 'regles_pipeline.dart';

// Appels à l'API du pipeline, mêmes routes que le site web.
class DepotPipeline {
  const DepotPipeline(this._dio);

  final Dio _dio;

  // Toutes les affaires visibles (opportunités, offres, projets), hors archivées.
  Future<Resultat<List<AffairePipeline>>> affaires() => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/projects', queryParameters: {'status': statutsPipeline});
        return _liste(reponse.data).map(AffairePipeline.depuisJson).where((a) => !a.archive).toList();
      });

  Future<Resultat<AffairePipeline>> affaire(int id) => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/projects/$id');
        final corps = reponse.data;
        final donnees = corps is Map && corps['data'] is Map ? corps['data'] : corps;
        return AffairePipeline.depuisJson(Map<String, dynamic>.from(donnees as Map));
      });

  Future<Resultat<List<Phase>>> phases(int idProjet) => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/projects/$idProjet/phases');
        return _liste(reponse.data).map(Phase.depuisJson).toList()..sort((a, b) => a.ordre.compareTo(b.ordre));
      });

  Future<Resultat<List<SprintProjet>>> sprints(int idProjet) => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/projects/$idProjet/sprints');
        return _liste(reponse.data).map(SprintProjet.depuisJson).toList()..sort((a, b) => a.ordre.compareTo(b.ordre));
      });

  Future<Resultat<List<Tache>>> taches(int idProjet) => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/projects/$idProjet/tasks');
        return _liste(reponse.data).map(Tache.depuisJson).toList()..sort((a, b) => a.ordre.compareTo(b.ordre));
      });

  // Rubriques de documents des projets (charte, devis, « Documents »…), dans l'ordre d'affichage.
  Future<Resultat<List<TypeDocumentProjet>>> typesDocuments() => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/document-types');
        return _liste(reponse.data).map(TypeDocumentProjet.depuisJson).where((t) => t.code.isNotEmpty).toList()
          ..sort((a, b) => a.ordre.compareTo(b.ordre));
      });

  // Dépôt d'un membre du projet : les fichiers vont dans la rubrique « Documents ».
  // Un document du Drive y est rattaché par son id (`documents_document_ids[]`), jamais copié.
  Future<Resultat<void>> deposerDocuments(int idProjet, List<File> fichiers, {List<int> idsDrive = const []}) => appelerApi(() async {
        final donnees = FormData();
        for (final id in idsDrive) {
          donnees.fields.add(MapEntry('documents_document_ids[]', '$id'));
        }
        for (final fichier in fichiers) {
          donnees.files.add(MapEntry('documents[]', await versEnvoi(fichier)));
        }
        await _dio.post<dynamic>('/projects/$idProjet/documents', data: donnees);
      });

  // Seul le client principal d'une offre peut la valider ; elle devient alors un projet.
  Future<Resultat<void>> validerOffre(int idProjet) => appelerApi(() async {
        await _dio.put<dynamic>('/projects/$idProjet/validate-offer');
      });

  Future<Resultat<List<MessageProjet>>> messages(int idDiscussion) => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/messages', queryParameters: {'discussion_id': idDiscussion});
        return _liste(reponse.data).map(MessageProjet.depuisJson).toList()..sort((a, b) => a.date.compareTo(b.date));
      });

  // Message texte, avec ou sans pièces jointes. L'éditeur du site web attend du HTML :
  // chaque ligne devient un paragraphe. Sans texte, le message liste les fichiers joints.
  // Les documents du Drive sont rattachés par leur id (`attachment_document_ids[]`), jamais copiés.
  Future<Resultat<void>> envoyerMessage(
    int idDiscussion,
    String texte, {
    List<File> fichiers = const [],
    List<({int id, String nom})> documentsDrive = const [],
  }) =>
      appelerApi(() async {
        final noms = [...fichiers.map((f) => f.uri.pathSegments.last), ...documentsDrive.map((d) => d.nom)];
        final contenu = texte.trim().isNotEmpty ? texteVersHtml(texte) : '<p>📎 ${noms.join(', ')}</p>';
        if (fichiers.isEmpty && documentsDrive.isEmpty) {
          await _dio.post<dynamic>('/messages', data: {'content': contenu, 'discussion_id': idDiscussion});
          return;
        }
        final donnees = FormData.fromMap({'content': contenu, 'discussion_id': '$idDiscussion'});
        for (final document in documentsDrive) {
          donnees.fields.add(MapEntry('attachment_document_ids[]', '${document.id}'));
        }
        for (final fichier in fichiers) {
          donnees.files.add(MapEntry('attachments[]', await versEnvoi(fichier)));
        }
        await _dio.post<dynamic>('/messages', data: donnees);
      });

  Future<Resultat<void>> modifierMessage(int idMessage, String texte) => appelerApi(() async {
        await _dio.put<dynamic>('/messages/$idMessage', data: {'content': texteVersHtml(texte)});
      });

  Future<Resultat<void>> supprimerMessage(int idMessage) => appelerApi(() async {
        await _dio.delete<dynamic>('/messages/$idMessage');
      });

  // Accepte une liste directe ou { data: [...] }.
  static List<Map<String, dynamic>> _liste(Object? corps) {
    final valeur = corps is Map ? corps['data'] : corps;
    return valeur is List ? valeur.whereType<Map<String, dynamic>>().toList() : const [];
  }
}

// Adresses à essayer pour ouvrir un document général, comme le site web :
// route du projet (charte, business case ou nom du fichier), puis document lié, puis stockage.
List<String> adressesDocument(AffairePipeline affaire, DocumentGeneral document) {
  final chemin = document.chemin;
  return [
    if (!document.epingle && chemin != null)
      chemin == affaire.cheminCharte
          ? '/projects/${affaire.id}/download-chart'
          : chemin == affaire.cheminBusinessCase
              ? '/projects/${affaire.id}/download-business-case'
              : '/projects/${affaire.id}/download-document/${Uri.encodeComponent(chemin.split('/').last)}',
    if (document.idDocument != null) '/documents/${document.idDocument}/download',
    if (chemin != null) Environnement.urlFichier(chemin),
  ];
}

final depotPipelineProvider = Provider<DepotPipeline>((ref) => DepotPipeline(ref.read(dioProvider)));

// Données partagées par la liste et la fiche, rechargées en tirant l'écran vers le bas.
final affairesProvider = FutureProvider<List<AffairePipeline>>((ref) async {
  return (await ref.read(depotPipelineProvider).affaires()).deballer();
});

final affaireProvider = FutureProvider.family<AffairePipeline, int>((ref, id) async {
  return (await ref.read(depotPipelineProvider).affaire(id)).deballer();
});

final phasesProvider = FutureProvider.family<List<Phase>, int>((ref, id) async {
  return (await ref.read(depotPipelineProvider).phases(id)).deballer();
});

final sprintsProvider = FutureProvider.family<List<SprintProjet>, int>((ref, id) async {
  return (await ref.read(depotPipelineProvider).sprints(id)).deballer();
});

final tachesProvider = FutureProvider.family<List<Tache>, int>((ref, id) async {
  return (await ref.read(depotPipelineProvider).taches(id)).deballer();
});

final typesDocumentsProvider = FutureProvider<List<TypeDocumentProjet>>((ref) async {
  return (await ref.read(depotPipelineProvider).typesDocuments()).deballer();
});

final messagesProvider = FutureProvider.family<List<MessageProjet>, int>((ref, idDiscussion) async {
  return (await ref.read(depotPipelineProvider).messages(idDiscussion)).deballer();
});
