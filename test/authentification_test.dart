import 'dart:convert';
import 'dart:typed_data';

import 'package:cnx_mobile/modules/authentification/depot_authentification.dart';
import 'package:cnx_mobile/modules/authentification/modeles_authentification.dart';
import 'package:cnx_mobile/modules/authentification/validations.dart';
import 'package:cnx_mobile/noyau/api/resultat.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

// Faux serveur : renvoie la réponse prévue et garde le corps de la dernière requête.
class _FauxServeur implements HttpClientAdapter {
  _FauxServeur(this.statut, this.reponse);

  final int statut;
  final Map<String, dynamic> reponse;
  Map<String, dynamic>? corpsRecu;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.data is Map) corpsRecu = Map<String, dynamic>.from(options.data as Map);
    return ResponseBody.fromString(
      jsonEncode(reponse),
      statut,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

DepotAuthentification _depot(_FauxServeur serveur) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = serveur;
  return DepotAuthentification(dio);
}

void main() {
  const utilisateur = {
    'id': 7,
    'first_name': 'Awa',
    'last_name': 'Diallo',
    'email': 'awa@exemple.com',
    'moderator': 'Responsable entreprise',
    'permissions': ['client.support', 'client.pipeline'],
  };

  test('connexion réussie : jetons et utilisateur', () async {
    final serveur = _FauxServeur(200, {
      'status': 'success',
      'token': 'a',
      'refresh_token': 'b',
      'user': utilisateur,
    });
    final resultat = await _depot(
      serveur,
    ).connecter(email: 'awa@exemple.com', motDePasse: 'secret');

    expect(serveur.corpsRecu, {'email': 'awa@exemple.com', 'password': 'secret'});
    final connexion = (resultat as Succes<ResultatConnexion>).donnee as ConnexionReussie;
    expect(connexion.jeton, 'a');
    expect(connexion.jetonRenouvellement, 'b');
    expect(connexion.utilisateur.nomComplet, 'Awa Diallo');
    expect(connexion.utilisateur.libelleRole, 'Responsable entreprise');
    expect(connexion.utilisateur.aLaPermission('client.support'), isTrue);
  });

  test('compte avec double authentification : jeton temporaire', () async {
    final serveur = _FauxServeur(200, {
      'status': 'two_factor_required',
      'two_factor_token': 'temp',
    });
    final resultat = await _depot(
      serveur,
    ).connecter(email: 'awa@exemple.com', motDePasse: 'secret');

    final etape = (resultat as Succes<ResultatConnexion>).donnee as DoubleAuthentificationRequise;
    expect(etape.jetonTemporaire, 'temp');
  });

  test('identifiants refusés : message du serveur', () async {
    final serveur = _FauxServeur(401, {'message': 'Email ou mot de passe incorrect.'});
    final resultat = await _depot(serveur).connecter(email: 'awa@exemple.com', motDePasse: 'faux');

    expect((resultat as Echec).erreur.message, 'Email ou mot de passe incorrect.');
  });

  test("code de récupération envoyé seul, sans le code de l'application", () async {
    final serveur = _FauxServeur(200, {
      'status': 'success',
      'token': 'a',
      'refresh_token': 'b',
      'user': utilisateur,
    });
    await _depot(
      serveur,
    ).validerDoubleAuthentification(jetonTemporaire: 'temp', codeRecuperation: 'abc-def');

    expect(serveur.corpsRecu, {'two_factor_token': 'temp', 'recovery_code': 'abc-def'});
  });

  test('demande d\'accès : noms de champs du site web', () {
    const demande = DemandeAcces(
      prenom: 'Awa',
      nom: 'Diallo',
      telephone: '+241 07 12 34 56',
      email: 'awa@exemple.com',
      domaineActivite: 'Logistique',
    );
    expect(demande.versJson()['business_domain'], 'Logistique');
    expect(demande.versJson()['first_name'], 'Awa');
  });

  test('validations des champs', () {
    expect(validerEmail('awa@exemple'), isNotNull);
    expect(validerEmail('awa@exemple.com'), isNull);
    expect(validerTelephone('+241 07 12 34 56'), isNull);
    expect(validerTelephone('abc'), isNotNull);
  });
}
