import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fournisseurs_noyau.dart';
import 'modeles_annonces.dart';

// Appels à l'API des annonces, mêmes routes que le site web côté client.
// Il n'existe pas de GET /events/{id} : une annonce seule se retrouve dans la liste.
class DepotAnnonces {
  const DepotAnnonces(this._dio);

  final Dio _dio;

  static List<Map<String, dynamic>> _liste(Object? corps) {
    var brute = corps is Map ? (corps['data'] ?? corps['comments']) : corps;
    if (brute is Map) brute = brute['data'] ?? brute['events'] ?? brute['comments'];
    return brute is List
        ? brute.whereType<Map>().map(Map<String, dynamic>.from).toList()
        : const [];
  }

  static int? _dernierePage(Object? corps) {
    var paginateur = corps;
    if (paginateur is Map && paginateur['data'] is Map) {
      paginateur = paginateur['data'];
    }
    final derniere = paginateur is Map ? paginateur['last_page'] : null;
    return derniere is num ? derniere.toInt() : int.tryParse('$derniere');
  }

  // GET /events : annonces visibles par le compte, y compris les mises en avant plus anciennes.
  Future<Resultat<List<Annonce>>> annonces() => appelerApi(() async {
    const pagesMax = 50;
    const parPage = 100;
    final annonces = <Annonce>[];
    final idsDejaVus = <int>{};
    for (var page = 1; page <= pagesMax; page++) {
      final reponse = await _dio.get<dynamic>(
        '/events',
        queryParameters: {'page': page, 'per_page': parPage},
      );
      final lot = _liste(reponse.data);
      if (lot.isEmpty) break;
      final nombreAvant = annonces.length;
      for (final json in lot) {
        final annonce = Annonce.depuisJson(json);
        if (idsDejaVus.add(annonce.id)) annonces.add(annonce);
      }
      final dernierePage = _dernierePage(reponse.data);
      if (dernierePage != null && page >= dernierePage) break;
      if (annonces.length == nombreAvant) break;
    }
    return annonces;
  });

  Future<Resultat<List<Reaction>>> reactions(int idAnnonce) => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/reactions/event/$idAnnonce');
    return _liste(reponse.data).map(Reaction.depuisJson).toList();
  });

  // Pose l'émoji s'il n'est pas déjà posé par le compte, le retire sinon.
  Future<Resultat<void>> basculerReaction(int idAnnonce, String emoji) => appelerApi(() async {
    await _dio.post<dynamic>('/reactions/event/$idAnnonce/toggle', data: {'emoji': emoji});
  });

  Future<Resultat<List<CommentaireAnnonce>>> commentaires(int idAnnonce) => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/events/$idAnnonce/comments');
    return CommentaireAnnonce.aplatir(_liste(reponse.data));
  });

  // Un commentaire, ou une réponse avec idParent.
  Future<Resultat<void>> commenter(int idAnnonce, String contenu, {int? idParent}) =>
      appelerApi(() async {
        await _dio.post<dynamic>(
          '/events/$idAnnonce/comments',
          data: {'content': contenu, 'parent_id': idParent},
        );
      });

  // Le serveur supprime aussi les réponses.
  Future<Resultat<void>> supprimerCommentaire(int idAnnonce, int idCommentaire) =>
      appelerApi(() async {
        await _dio.delete<dynamic>('/events/$idAnnonce/comments/$idCommentaire');
      });

  // Profil d'un auteur de commentaire que l'API ne joint pas.
  Future<Resultat<PersonneAnnonce?>> personne(int id) => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/users/$id');
    final corps = reponse.data;
    return PersonneAnnonce.depuisJson(corps is Map && corps['data'] is Map ? corps['data'] : corps);
  });
}

final depotAnnoncesProvider = Provider<DepotAnnonces>(
  (ref) => DepotAnnonces(ref.read(dioProvider)),
);

final annoncesProvider = FutureProvider<List<Annonce>>((ref) async {
  return (await ref.read(depotAnnoncesProvider).annonces()).deballer();
});

final reactionsAnnonceProvider = FutureProvider.autoDispose.family<List<Reaction>, int>((
  ref,
  id,
) async {
  return (await ref.read(depotAnnoncesProvider).reactions(id)).deballer();
});

final commentairesAnnonceProvider = FutureProvider.autoDispose
    .family<List<CommentaireAnnonce>, int>((ref, id) async {
      return (await ref.read(depotAnnoncesProvider).commentaires(id)).deballer();
    });

// Une seule demande par auteur ; un profil introuvable donne null.
final personneProvider = FutureProvider.family<PersonneAnnonce?, int>((ref, id) async {
  return switch (await ref.read(depotAnnoncesProvider).personne(id)) {
    Succes(:final donnee) => donnee,
    Echec() => null,
  };
});
