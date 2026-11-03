import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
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

  Future<Resultat<List<DocumentProjet>>> documents(int idProjet) => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/documents', queryParameters: {'project_id': idProjet, 'per_page': 100});
        final corps = reponse.data;
        final conteneur = corps is Map && corps['data'] is Map ? corps['data'] : corps;
        return _liste(conteneur).map(DocumentProjet.depuisJson).toList();
      });

  Future<Resultat<List<MessageProjet>>> messages(int idDiscussion) => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/messages', queryParameters: {'discussion_id': idDiscussion});
        return _liste(reponse.data).map(MessageProjet.depuisJson).toList()..sort((a, b) => a.date.compareTo(b.date));
      });

  // Message texte : l'éditeur du site web attend du HTML, chaque ligne devient un paragraphe.
  Future<Resultat<void>> envoyerMessage(int idDiscussion, String texte) => appelerApi(() async {
        const echappement = HtmlEscape(HtmlEscapeMode.element);
        final html = texte.trim().split('\n').map((ligne) => '<p>${echappement.convert(ligne)}</p>').join();
        await _dio.post<dynamic>('/messages', data: {'content': html, 'discussion_id': idDiscussion});
      });

  // Accepte une liste directe ou { data: [...] }.
  static List<Map<String, dynamic>> _liste(Object? corps) {
    final valeur = corps is Map ? corps['data'] : corps;
    return valeur is List ? valeur.whereType<Map<String, dynamic>>().toList() : const [];
  }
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

final documentsProjetProvider = FutureProvider.family<List<DocumentProjet>, int>((ref, id) async {
  return (await ref.read(depotPipelineProvider).documents(id)).deballer();
});

final messagesProvider = FutureProvider.family<List<MessageProjet>, int>((ref, idDiscussion) async {
  return (await ref.read(depotPipelineProvider).messages(idDiscussion)).deballer();
});
