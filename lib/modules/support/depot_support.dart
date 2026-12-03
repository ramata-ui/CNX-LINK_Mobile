import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/configuration/environnement.dart';
import '../../noyau/fichiers/classement_document.dart';
import '../../noyau/format/texte_html.dart';
import '../../noyau/fournisseurs_noyau.dart';
import 'modeles_support.dart';
import 'regles_support.dart';

// Appels à l'API des requêtes, mêmes routes que le site web (fonctionnalites/requetes/api).
class DepotSupport {
  const DepotSupport(this._dio);

  final Dio _dio;

  // Le serveur ignore per_page et répond par pages de dix : lecture jusqu'à une page vide.
  static const _pagesMax = 50;

  // Requêtes envoyées ou reçues par le compte, toutes pages.
  Future<Resultat<List<RequeteSupport>>> requetes() => appelerApi(() async {
    final toutes = <RequeteSupport>[];
    for (var page = 1; page <= _pagesMax; page++) {
      final reponse = await _dio.get<dynamic>(
        '/requests',
        queryParameters: {'page': page, 'per_page': 100},
      );
      final lot = _liste(reponse.data);
      if (lot.isEmpty) break;
      toutes.addAll(lot.map(RequeteSupport.depuisJson));
    }
    return toutes..sort((a, b) => (b.creeLe ?? DateTime(0)).compareTo(a.creeLe ?? DateTime(0)));
  });

  Future<Resultat<RequeteSupport>> requete(int id) => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/requests/$id');
    return RequeteSupport.depuisJson(_objet(reponse.data));
  });

  // Du plus ancien au plus récent. La liste arrive sous comments, data ou directement.
  Future<Resultat<List<CommentaireRequete>>> commentaires(int id) => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/requests/$id/comments');
    final corps = reponse.data;
    final brut = corps is Map ? (corps['comments'] ?? corps['data']) : corps;
    return _liste(brut).map(CommentaireRequete.depuisJson).toList()
      ..sort((a, b) => (a.date ?? DateTime(0)).compareTo(b.date ?? DateTime(0)));
  });

  // Photo de profil d'un compte (GET /users/{id}), comme le site web : les routes
  // des requêtes ne renvoient pas les photos. null sans vraie photo.
  Future<Resultat<String?>> photoCompte(int id) => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/users/$id');
    final corps = reponse.data;
    final compte = corps is Map && corps['data'] is Map ? corps['data'] : corps;
    if (compte is! Map) return null;
    final photo = vraiePhoto(
      chemin: compte['profile_photo_path'] as String?,
      adresse: compte['profile_photo_url'] as String?,
    );
    return photo == null ? null : Environnement.urlFichier(photo);
  });

  // Ouvrir la conversation marque ses messages comme lus pour le compte.
  Future<Resultat<void>> marquerLu(int id) => appelerApi(() async {
    await _dio.post<dynamic>('/requests/$id/comments/read');
  });

  // Un fichier seul : son nom sert de texte (le serveur exige une description).
  // Le fichier part avec son classement (catégorie, sous-catégorie, type de document).
  Future<Resultat<void>> envoyerCommentaire(int id, String texte, {FichierClasse? fichier}) =>
      appelerApi(() async {
        final contenu = texte.trim().isNotEmpty ? texte.trim() : (fichier?.nom ?? '');
        final donnees = FormData.fromMap({'description': contenu});
        // Fichier du téléphone avec son classement, ou document du Drive par son id.
        await fichier?.ajouterA(donnees, 'attachment');
        await _dio.post<dynamic>('/requests/$id/comments', data: donnees);
      });

  Future<Resultat<List<CategorieSupport>>> categories() => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/support-categories');
    return ordonnerCatalogue(_liste(reponse.data).map(CategorieSupport.depuisJson).toList());
  });

  // Priorités proposées (codes de `priorities`), avec les libellés du catalogue (`data`).
  Future<Resultat<List<PrioriteRequete>>> priorites() => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/request-priorities');
    final corps = reponse.data is Map ? reponse.data as Map : const {};
    final catalogue = _liste(corps['data'])
      ..sort(
        (a, b) => ((a['display_order'] as num?) ?? 0).compareTo((b['display_order'] as num?) ?? 0),
      );
    final libelles = {for (final p in catalogue) '${p['code']}': '${p['label'] ?? p['code']}'};
    final codes = corps['priorities'] is List
        ? (corps['priorities'] as List).map((code) => '$code').toList()
        : [
            for (final p in catalogue)
              if (p['is_active'] != false && p['is_active'] != 0) '${p['code']}',
          ];
    return [
      for (final code in codes)
        if (!estPrioriteRetiree(code)) PrioriteRequete(code: code, libelle: libelles[code] ?? code),
    ];
  });

  // Le client n'envoie pas de destinataires : le serveur adresse la requête à l'équipe CNX.
  // Le serveur ne garde encore qu'une pièce jointe (`attachment`).
  // Renvoie l'identifiant de la requête créée (`data.id` ou `id`, comme le site), s'il est donné.
  Future<Resultat<int?>> creer({
    required String sujet,
    required int idType,
    required String priorite,
    required String description,
    int? idProjet,
    int? idOffre,
    int? idDomaine,
    FichierClasse? fichier,
  }) => appelerApi(() async {
    final donnees = FormData.fromMap({
      'subject': sujet.trim(),
      'support_type_id': '$idType',
      'priority': priorite,
      if (description.trim().isNotEmpty) 'description': texteVersHtml(description),
      if (idProjet != null) 'project_id': '$idProjet',
      // Demande d'offre ou d'engagement depuis Mes demandes : l'opportunité générée en hérite.
      if (idOffre != null) 'capability_domain_offer_id': '$idOffre',
      if (idDomaine != null) 'capability_domain_id': '$idDomaine',
    });
    // Fichier du téléphone avec son classement, ou document du Drive par son id.
    await fichier?.ajouterA(donnees, 'attachment');
    final reponse = await _dio.post<dynamic>('/requests', data: donnees);
    return idRequeteCreee(reponse.data);
  });

  // Réservé à l'auteur, dans les six heures.
  Future<Resultat<void>> annuler(int id) => appelerApi(() async {
    await _dio.put<dynamic>('/requests/$id/cancel', data: {'reason': ''});
  });

  Future<Resultat<void>> approuver(int id) => appelerApi(() async {
    await _dio.put<dynamic>('/requests/$id/approve');
  });

  Future<Resultat<void>> rejeter(int id, String motif) => appelerApi(() async {
    await _dio.put<dynamic>('/requests/$id/reject', data: {'reason': motif.trim()});
  });

  // Clôture d'une requête reçue et à son nom ; la note de résolution est obligatoire.
  Future<Resultat<void>> traiter(int id, String noteResolution) => appelerApi(() async {
    await _dio.put<dynamic>(
      '/requests/$id/treat',
      data: {'resolution_note': noteResolution.trim(), 'ai_escalation_rating': null},
    );
  });

  // Note de la résolution par l'auteur, une seule fois.
  Future<Resultat<void>> noter(int id, int note, String commentaire) => appelerApi(() async {
    await _dio.post<dynamic>(
      '/requests/$id/rate',
      data: {'score': note, if (commentaire.trim().isNotEmpty) 'comment': commentaire.trim()},
    );
  });

  // Une requête traitée repasse « en attente », sans personne en charge. Créateur seul.
  Future<Resultat<void>> rouvrir(int id) => appelerApi(() async {
    await _dio.put<dynamic>('/requests/$id/reopen');
  });

  static Map<String, dynamic> _objet(Object? corps) {
    final donnees = corps is Map && corps['data'] is Map ? corps['data'] : corps;
    return donnees is Map ? Map<String, dynamic>.from(donnees) : const {};
  }

  // Accepte une liste directe ou { data: [...] }.
  static List<Map<String, dynamic>> _liste(Object? corps) {
    final valeur = corps is Map ? corps['data'] : corps;
    return valeur is List
        ? valeur.whereType<Map>().map(Map<String, dynamic>.from).toList()
        : const [];
  }
}

final depotSupportProvider = Provider<DepotSupport>((ref) => DepotSupport(ref.read(dioProvider)));

final requetesProvider = FutureProvider<List<RequeteSupport>>((ref) async {
  return (await ref.read(depotSupportProvider).requetes()).deballer();
});

// Une seule lecture par compte pendant la session ; une erreur donne simplement les initiales.
final photoCompteProvider = FutureProvider.family<String?, int>((ref, id) async {
  return switch (await ref.read(depotSupportProvider).photoCompte(id)) {
    Succes(:final donnee) => donnee,
    Echec() => null,
  };
});

final requeteProvider = FutureProvider.family<RequeteSupport, int>((ref, id) async {
  return (await ref.read(depotSupportProvider).requete(id)).deballer();
});

final commentairesRequeteProvider = FutureProvider.family<List<CommentaireRequete>, int>((
  ref,
  id,
) async {
  return (await ref.read(depotSupportProvider).commentaires(id)).deballer();
});

final categoriesSupportProvider = FutureProvider<List<CategorieSupport>>((ref) async {
  return (await ref.read(depotSupportProvider).categories()).deballer();
});

final prioritesRequeteProvider = FutureProvider<List<PrioriteRequete>>((ref) async {
  return (await ref.read(depotSupportProvider).priorites()).deballer();
});
