import 'package:dio/dio.dart';

import '../configuration/environnement.dart';

// Fabrique du client HTTP : adresse de l'API et délais d'attente.
// Les intercepteurs sont fournis de l'extérieur (voir fournisseurs_noyau.dart).
abstract final class ClientApi {
  static Dio creer({List<Interceptor> intercepteurs = const []}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: Environnement.urlApi,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        contentType: Headers.jsonContentType,
      ),
    );
    dio.interceptors.addAll(intercepteurs);
    return dio;
  }
}
