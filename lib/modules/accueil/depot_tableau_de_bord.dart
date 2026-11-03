import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fournisseurs_noyau.dart';
import 'modeles_tableau_de_bord.dart';

// Appels à l'API du tableau de bord, mêmes routes que le site web.
class DepotTableauDeBord {
  const DepotTableauDeBord(this._dio);

  final Dio _dio;

  // Limite de sécurité pour les listes paginées, comme sur le site web.
  static const _pagesMax = 50;
  static const _parPage = 100;

  Future<Resultat<List<Projet>>> projets() => appelerApi(() async {
        final reponse = await _dio.get<Map<String, dynamic>>('/projects');
        return _liste(reponse.data?['data']).map(Projet.depuisJson).toList();
      });

  // Toutes les requêtes envoyées ou reçues, page après page jusqu'à une page vide.
  Future<Resultat<List<Requete>>> requetes() => appelerApi(() async {
        final toutes = <Requete>[];
        for (var page = 1; page <= _pagesMax; page++) {
          final reponse = await _dio.get<Map<String, dynamic>>(
            '/requests',
            queryParameters: {'page': page, 'per_page': _parPage},
          );
          final lot = _liste(reponse.data?['data']);
          if (lot.isEmpty) break;
          toutes.addAll(lot.map(Requete.depuisJson));
        }
        return toutes;
      });

  Future<Resultat<List<Evenement>>> evenements() => appelerApi(() async {
        final reponse = await _dio.get<Map<String, dynamic>>('/events');
        return _liste(reponse.data?['data']).map(Evenement.depuisJson).toList();
      });

  // Documents du module Documents (pagination Laravel).
  Future<Resultat<List<DocumentResume>>> documentsGeres() => appelerApi(() async {
        final documents = <DocumentResume>[];
        for (var page = 1; page <= _pagesMax; page++) {
          final reponse = await _dio.get<dynamic>('/documents', queryParameters: {'page': page, 'per_page': _parPage});
          final corps = reponse.data;
          final conteneur = corps is Map && corps['data'] is Map ? corps['data'] as Map : corps;
          final lot = conteneur is List ? _liste(conteneur) : _liste(conteneur is Map ? conteneur['data'] : null);
          documents.addAll(lot.map(DocumentResume.depuisDocument));
          final pageCourante = conteneur is Map ? conteneur['current_page'] : null;
          final dernierePage = conteneur is Map ? conteneur['last_page'] : null;
          if (lot.isEmpty || pageCourante is! int || dernierePage is! int || pageCourante >= dernierePage) break;
        }
        return documents;
      });

  // Documents hérités des modules (pièces jointes des requêtes, projets…) visibles par le compte.
  Future<Resultat<List<DocumentResume>>> documentsHerites() => appelerApi(() async {
        final documents = <DocumentResume>[];
        for (var page = 1; page <= _pagesMax; page++) {
          final reponse = await _dio.get<Map<String, dynamic>>(
            '/user-media',
            queryParameters: {'page': page, 'per_page': _parPage},
          );
          final corps = reponse.data ?? const {};
          final interieur = corps['data'];
          final lot = _liste(interieur is Map ? interieur['documents'] : corps['documents']);
          documents.addAll(lot.map(DocumentResume.depuisMedia));
          final total = corps['total_count'];
          if (lot.isEmpty || (total is int && documents.length >= total)) break;
        }
        return documents;
      });

  // Phases et sprints d'un projet ; le serveur ne renvoie que les phases visibles par le client.
  Future<Resultat<AvancementProjet>> avancement(int idProjet) => appelerApi(() async {
        final reponses = await Future.wait([
          _dio.get<Map<String, dynamic>>('/projects/$idProjet/phases'),
          _dio.get<Map<String, dynamic>>('/projects/$idProjet/sprints'),
        ]);
        return AvancementProjet(
          idsPhases: _liste(reponses[0].data?['data']).map((p) => p['id']).whereType<int>().toList(),
          sprints: _liste(reponses[1].data?['data']).map(Sprint.depuisJson).toList(),
        );
      });

  static List<Map<String, dynamic>> _liste(Object? valeur) =>
      valeur is List ? valeur.whereType<Map<String, dynamic>>().toList() : const [];
}

final depotTableauDeBordProvider = Provider<DepotTableauDeBord>((ref) => DepotTableauDeBord(ref.read(dioProvider)));
