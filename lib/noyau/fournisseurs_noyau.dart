import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api/client_api.dart';
import 'api/intercepteur_authentification.dart';
import 'session/session.dart';
import 'stockage/preferences_locales.dart';
import 'stockage/stockage_securise.dart';

// Fournisseurs Riverpod partagés par tous les modules.

final stockageSecuriseProvider = Provider<StockageSecurise>((ref) => const StockageSecurise());

final preferencesLocalesProvider = Provider<PreferencesLocales>(
  (ref) => PreferencesLocales(SharedPreferencesAsync()),
);

// Client HTTP authentifié : chaque dépôt de module l'utilise pour appeler l'API.
final dioProvider = Provider<Dio>((ref) {
  final intercepteur = IntercepteurAuthentification(
    stockage: ref.read(stockageSecuriseProvider),
    surSessionExpiree: () => ref.read(sessionProvider.notifier).fermer(),
  );
  final dio = ClientApi.creer(intercepteurs: [intercepteur]);
  intercepteur.rattacher(dio);
  return dio;
});
