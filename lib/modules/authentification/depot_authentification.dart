import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/session/utilisateur.dart';
import 'modeles_authentification.dart';

// Appels à l'API pour l'accès à l'application, repris du site web CNX-LINK.
class DepotAuthentification {
  const DepotAuthentification(this._dio);

  final Dio _dio;

  // POST /login { email, password }
  Future<Resultat<ResultatConnexion>> connecter({
    required String email,
    required String motDePasse,
  }) {
    return appelerApi(() async {
      final reponse = await _dio.post<Map<String, dynamic>>(
        '/login',
        data: {'email': email, 'password': motDePasse},
      );
      return _lireConnexion(reponse.data!);
    });
  }

  // POST /login/two-factor-challenge : code à 6 chiffres, ou code de récupération (jamais les deux).
  Future<Resultat<ResultatConnexion>> validerDoubleAuthentification({
    required String jetonTemporaire,
    String? code,
    String? codeRecuperation,
  }) {
    return appelerApi(() async {
      final reponse = await _dio.post<Map<String, dynamic>>(
        '/login/two-factor-challenge',
        data: {
          'two_factor_token': jetonTemporaire,
          if (codeRecuperation != null) 'recovery_code': codeRecuperation else 'code': code,
        },
      );
      return _lireConnexion(reponse.data!);
    });
  }

  // POST /forgot-password : le serveur envoie un lien de réinitialisation par e-mail.
  Future<Resultat<void>> demanderReinitialisation(String email) {
    return appelerApi(() async {
      // Réponse lue telle quelle : un corps qui n'est pas un objet JSON (texte,
      // vide) ne doit pas être pris pour une coupure de réseau.
      final reponse = await _dio.post<dynamic>('/forgot-password', data: {'email': email});
      final donnees = reponse.data;
      _verifierSucces(
        donnees is Map<String, dynamic> ? donnees : null,
        'Impossible d\'envoyer le lien. Réessayez plus tard.',
      );
    });
  }

  // GET /organization-types : catalogue public du formulaire de demande d'accès.
  Future<Resultat<List<TypeOrganisation>>> typesOrganisation() {
    return appelerApi(() async {
      final reponse = await _dio.get<dynamic>('/organization-types');
      final donnees = reponse.data;
      final liste = donnees is Map ? donnees['data'] : donnees;
      if (liste is! List) return const <TypeOrganisation>[];
      return liste
          .whereType<Map<String, dynamic>>()
          .where((type) => type['is_active'] != false)
          .map(TypeOrganisation.depuisJson)
          .toList();
    });
  }

  // POST /access-requests : la demande est examinée par l'équipe CNX.
  Future<Resultat<void>> envoyerDemandeAcces(DemandeAcces demande) {
    return appelerApi(() async {
      await _dio.post<dynamic>('/access-requests', data: demande.versJson());
    });
  }

  ResultatConnexion _lireConnexion(Map<String, dynamic> donnees) {
    final statut = donnees['status'];
    final jetonTemporaire = donnees['two_factor_token'];
    if (statut == 'two_factor_required' && jetonTemporaire is String) {
      return DoubleAuthentificationRequise(jetonTemporaire);
    }
    if (statut == 'success') {
      return ConnexionReussie(
        jeton: donnees['token'] as String,
        jetonRenouvellement: donnees['refresh_token'] as String,
        utilisateur: Utilisateur.depuisJson(donnees['user'] as Map<String, dynamic>),
      );
    }
    throw DioException(
      requestOptions: RequestOptions(path: '/login'),
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: RequestOptions(path: '/login'),
        statusCode: 401,
        data: {'message': donnees['message'] ?? 'Identifiants incorrects.'},
      ),
    );
  }

  // Ces routes répondent parfois 200 avec { status: "error", message }.
  void _verifierSucces(Map<String, dynamic>? donnees, String messageParDefaut) {
    if (donnees == null || donnees['status'] == 'success') return;
    throw DioException(
      requestOptions: RequestOptions(),
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: RequestOptions(),
        statusCode: 400,
        data: {'message': donnees['message'] ?? messageParDefaut},
      ),
    );
  }
}

final depotAuthentificationProvider = Provider<DepotAuthentification>(
  (ref) => DepotAuthentification(ref.read(dioProvider)),
);
