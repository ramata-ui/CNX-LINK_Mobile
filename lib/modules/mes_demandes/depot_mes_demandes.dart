import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/configuration/environnement.dart';
import '../../noyau/fournisseurs_noyau.dart';
import 'modeles_mes_demandes.dart';

// Appels de Mes demandes, mêmes routes que l'accueil client du site web.
class DepotMesDemandes {
  const DepotMesDemandes(this._dio);

  final Dio _dio;

  // Domaines (avec les offres où le compte a une requête active) et plateformes, en parallèle.
  Future<Resultat<CatalogueCapacites>> catalogue() => appelerApi(() async {
    final reponses = await Future.wait([
      _dio.get<dynamic>('/capability-domains'),
      _dio.get<dynamic>('/cnx-platforms'),
    ]);
    final domaines = reponses[0].data;
    final plateformes = reponses[1].data;
    List<Map<String, dynamic>> donnees(Object? r) => r is Map && r['data'] is List
        ? [
            for (final e in r['data'] as List)
              if (e is Map) Map<String, dynamic>.from(e),
          ]
        : const [];
    return CatalogueCapacites(
      domaines: donnees(domaines).map(DomaineCapacite.depuisJson).toList()
        ..sort((a, b) => a.ordre.compareTo(b.ordre)),
      plateformes: donnees(plateformes).map(PlateformeCnx.depuisJson).toList()
        ..sort((a, b) => a.ordre.compareTo(b.ordre)),
      idsOffresEnCours: {
        if (domaines is Map && domaines['ongoing_offer_ids'] is List)
          for (final id in domaines['ongoing_offer_ids'] as List) ?int.tryParse('$id'),
      },
    );
  });

  // Accès réel du compte à chaque plateforme (GET /cnx-platforms/my-access).
  Future<Resultat<Map<int, bool>>> mesAcces() => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/cnx-platforms/my-access');
    final liste = reponse.data is Map && reponse.data['data'] is List
        ? reponse.data['data'] as List
        : const [];
    return {
      for (final p in liste)
        if (p is Map && int.tryParse('${p['id']}') != null)
          int.parse('${p['id']}'): p['access'] == true || p['access'] == 1,
    };
  });

  // Accès CNX ONE lu en direct, et les entreprises du compte.
  Future<Resultat<EtatCnxOne>> etatCnxOne() => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/users/me');
    return EtatCnxOne.depuisJson(reponse.data);
  });

  // Adresse d'ouverture de CNX ONE par le portail unique (POST /oauth/authorize).
  // Sans entreprise, le serveur prend l'entreprise principale.
  Future<Resultat<String>> autorisationCnxOne({int? idEntreprise}) => appelerApi(() async {
    final reponse = await _dio.post<dynamic>(
      '/oauth/authorize',
      data: {'redirect_uri': Environnement.urlRetourCnxOne, 'enterprise_id': ?idEntreprise},
    );
    final donnees = reponse.data is Map ? reponse.data as Map : const {};
    final adresse = donnees['redirect_url'];
    if (donnees['status'] != 'success' || adresse is! String || adresse.isEmpty) {
      throw DioException(
        requestOptions: reponse.requestOptions,
        response: reponse,
        message: donnees['message'] as String? ?? "Impossible d'initier la connexion à CNX ONE.",
      );
    }
    return adresse;
  });
}

final depotMesDemandesProvider = Provider<DepotMesDemandes>(
  (ref) => DepotMesDemandes(ref.read(dioProvider)),
);

final catalogueCapacitesProvider = FutureProvider<CatalogueCapacites>((ref) async {
  return (await ref.read(depotMesDemandesProvider).catalogue()).deballer();
});

// En cas d'échec, aucun accès : les plateformes s'affichent « Sur demande ».
final mesAccesPlateformesProvider = FutureProvider<Map<int, bool>>((ref) async {
  return switch (await ref.read(depotMesDemandesProvider).mesAcces()) {
    Succes(:final donnee) => donnee,
    Echec() => const {},
  };
});

final etatCnxOneProvider = FutureProvider<EtatCnxOne>((ref) async {
  return switch (await ref.read(depotMesDemandesProvider).etatCnxOne()) {
    Succes(:final donnee) => donnee,
    Echec() => const EtatCnxOne(actif: false, entreprises: []),
  };
});
