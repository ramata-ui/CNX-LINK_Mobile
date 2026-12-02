import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'resultat.dart';

// Transforme une erreur Dio en ExceptionCnx avec un message lisible.
// Les erreurs de l'API Laravel ont la forme { "message": "...", "errors": { "champ": ["..."] } }.
ExceptionCnx convertirErreurDio(DioException erreur) {
  // En développement, la vraie cause s'affiche dans le terminal de flutter run.
  if (kDebugMode) {
    debugPrint(
      'Erreur API ${erreur.requestOptions.method} ${erreur.requestOptions.uri} : '
      '${erreur.type.name} | ${erreur.message ?? ''} | ${erreur.error ?? ''}',
    );
  }
  switch (erreur.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return const DelaiDepasseException();
    case DioExceptionType.unknown when _reponseIllisible(erreur.error):
      return const ServeurException('Réponse inattendue du serveur. Réessayez plus tard.');
    case DioExceptionType.connectionError:
    case DioExceptionType.unknown:
      return const SansConnexionException();
    case DioExceptionType.badCertificate:
      return const ServeurException('Connexion sécurisée impossible avec le serveur.');
    case DioExceptionType.cancel:
      return const ServeurException('Requête annulée.');
    case DioExceptionType.badResponse:
      return _convertirReponse(erreur.response);
  }
}

// Réponse reçue mais impossible à lire (corps qui n'a pas la forme attendue) :
// le réseau fonctionne, ce n'est pas une coupure.
bool _reponseIllisible(Object? cause) => cause is TypeError || cause is FormatException;

// Exécute un appel et range le résultat dans un Resultat, sans laisser passer d'exception.
Future<Resultat<T>> appelerApi<T>(Future<T> Function() appel) async {
  try {
    return Succes(await appel());
  } on DioException catch (erreur) {
    return Echec(convertirErreurDio(erreur));
  }
}

ExceptionCnx _convertirReponse(Response<dynamic>? reponse) {
  final message = _lireMessage(reponse?.data);

  return switch (reponse?.statusCode) {
    401 => message == null ? const NonAutoriseException() : NonAutoriseException(message),
    403 => message == null ? const AccesRefuseException() : AccesRefuseException(message),
    404 => message == null ? const IntrouvableException() : IntrouvableException(message),
    422 => ValidationException(
      message ?? 'Certaines informations sont invalides.',
      _lireErreursChamps(reponse?.data),
    ),
    _ => message == null ? const ServeurException() : ServeurException(message),
  };
}

String? _lireMessage(Object? donnees) {
  if (donnees is Map) {
    final message = donnees['message'];
    if (message is String && message.isNotEmpty) return message;
  }
  return null;
}

// Garde le premier message de chaque champ en erreur.
Map<String, String> _lireErreursChamps(Object? donnees) {
  if (donnees is! Map || donnees['errors'] is! Map) return const {};
  final erreurs = <String, String>{};
  (donnees['errors'] as Map).forEach((champ, messages) {
    if (messages is List && messages.isNotEmpty) {
      erreurs['$champ'] = '${messages.first}';
    } else if (messages is String) {
      erreurs['$champ'] = messages;
    }
  });
  return erreurs;
}
