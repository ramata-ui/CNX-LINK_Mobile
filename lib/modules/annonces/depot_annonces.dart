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
    final brute = corps is Map ? (corps['data'] ?? corps['comments']) : corps;
    return brute is List
        ? brute.whereType<Map>().map(Map<String, dynamic>.from).toList()
        : const [];
  }

  // GET /events : annonces visibles par le compte, le serveur filtre selon ses droits.
  Future<Resultat<List<Annonce>>> annonces() => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/events');
    return _liste(reponse.data).map(Annonce.depuisJson).toList();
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
