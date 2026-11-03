import 'dart:async';

import 'package:dio/dio.dart';

import '../stockage/stockage_securise.dart';

// Ajoute le jeton Bearer à chaque requête et gère son expiration :
// sur une erreur 401, on appelle POST /refresh puis on rejoue la requête.
// Si le renouvellement échoue, la session est effacée et [surSessionExpiree] est appelé.
class IntercepteurAuthentification extends Interceptor {
  IntercepteurAuthentification({required this.stockage, required this.surSessionExpiree});

  final StockageSecurise stockage;
  final Future<void> Function() surSessionExpiree;

  // Le client Dio auquel l'intercepteur est rattaché, pour le renouvellement et le rejeu.
  Dio? _dio;

  // Un seul renouvellement à la fois : le backend fait tourner le jeton de
  // renouvellement, donc deux appels simultanés avec le même jeton échoueraient.
  Completer<bool>? _renouvellementEnCours;

  // Routes publiques : pas de jeton envoyé, pas de renouvellement sur 401.
  static const _routesPubliques = [
    '/login',
    '/login/two-factor-challenge',
    '/refresh',
    '/forgot-password',
    '/reset-password',
    '/access-requests',
  ];

  void rattacher(Dio dio) => _dio = dio;

  bool _estPublique(String chemin) => _routesPubliques.any(chemin.endsWith);

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_estPublique(options.path)) {
      final jeton = await stockage.lireJeton();
      if (jeton != null) options.headers['Authorization'] = 'Bearer $jeton';
    }
    options.headers['Accept'] = 'application/json';
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final nonAutorise = err.response?.statusCode == 401;
    if (!nonAutorise || _estPublique(err.requestOptions.path)) {
      handler.next(err);
      return;
    }

    if (!await _renouveler()) {
      await stockage.effacerSession();
      await surSessionExpiree();
      handler.next(err);
      return;
    }

    try {
      handler.resolve(await _dio!.fetch<dynamic>(err.requestOptions));
    } on DioException catch (erreurRejeu) {
      handler.next(erreurRejeu);
    }
  }

  Future<bool> _renouveler() {
    final enCours = _renouvellementEnCours;
    if (enCours != null) return enCours.future;

    final completer = Completer<bool>();
    _renouvellementEnCours = completer;
    _appelerRenouvellement().then(completer.complete).whenComplete(() => _renouvellementEnCours = null);
    return completer.future;
  }

  // POST /refresh { refresh_token } renvoie { token, refresh_token } (même format que le web).
  Future<bool> _appelerRenouvellement() async {
    final jetonRenouvellement = await stockage.lireJetonRenouvellement();
    if (jetonRenouvellement == null) return false;

    try {
      final reponse = await _dio!.post<Map<String, dynamic>>(
        '/refresh',
        data: {'refresh_token': jetonRenouvellement},
      );
      final jeton = reponse.data?['token'] as String?;
      final nouveauJetonRenouvellement = reponse.data?['refresh_token'] as String?;
      if (jeton == null || nouveauJetonRenouvellement == null) return false;

      await stockage.enregistrerSession(jeton: jeton, jetonRenouvellement: nouveauJetonRenouvellement);
      return true;
    } on DioException {
      return false;
    }
  }
}
