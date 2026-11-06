import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import 'modeles_notifications.dart';

// Appels à l'API des notifications, mêmes routes que la cloche du site web.
class DepotNotifications {
  const DepotNotifications(this._dio);

  final Dio _dio;

  static const taillePage = 12;

  // La version paginée n'honore pas encore la catégorie : elle part quand même,
  // et l'écran refiltre ce qui est chargé en attendant.
  Future<Resultat<PageNotifications>> page(
    int idUtilisateur, {
    required int numero,
    bool nonLuesSeulement = false,
    CategorieNotification? categorie,
  }) =>
      appelerApi(() async {
        final reponse = await _dio.get<dynamic>(
          '/notifications/user/$idUtilisateur/paginated',
          queryParameters: {
            'per_page': taillePage,
            'page': numero,
            if (nonLuesSeulement) 'unread_only': 1,
            'category': ?categorie?.code,
          },
        );
        return PageNotifications.depuisJson(reponse.data);
      });

  Future<Resultat<void>> marquerLue(String id) => appelerApi(() async {
        await _dio.patch<dynamic>('/notifications/$id/read', data: const <String, dynamic>{});
      });

  Future<Resultat<void>> toutMarquerLu() => appelerApi(() async {
        await _dio.patch<dynamic>('/notifications/mark-all-read', data: const <String, dynamic>{});
      });
}

final depotNotificationsProvider = Provider<DepotNotifications>((ref) => DepotNotifications(ref.read(dioProvider)));

// Nombre de non lues pour la pastille de la cloche, relu chaque minute
// (le site web le reçoit en temps réel, ce que l'application ne fait pas).
final nombreNotificationsNonLuesProvider = FutureProvider<int>((ref) async {
  final minuteur = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(minuteur.cancel);
  final utilisateur = await ref.watch(utilisateurConnecteProvider.future);
  if (utilisateur == null) return 0;
  final resultat = await ref.read(depotNotificationsProvider).page(utilisateur.id, numero: 1, nonLuesSeulement: true);
  return switch (resultat) {
    Succes(:final donnee) => donnee.nonLues,
    Echec() => 0,
  };
});
