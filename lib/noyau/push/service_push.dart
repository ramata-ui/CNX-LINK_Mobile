import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../modules/notifications/depot_notifications.dart';
import '../../modules/notifications/modeles_notifications.dart';
import '../api/exceptions_reseau.dart';
import '../api/resultat.dart';
import '../fournisseurs_noyau.dart';
import '../navigation/ouverture_liens.dart';
import '../navigation/routes.dart';
import '../navigation/routeur.dart';
import '../session/utilisateur_connecte.dart';

// Notifications push (Firebase Cloud Messaging), comme le canal FCM du site web
// (fonctionnalites/notifications/api) :
// - à la connexion, l'accord est demandé puis l'identifiant du téléphone part
//   au serveur (POST /users/{id}/fcm-token), et repart s'il change ;
// - application fermée ou en arrière-plan, Android affiche lui-même la notification ;
//   application ouverte, elle est affichée ici ;
// - un appui ouvre l'écran concerné, avec les mêmes règles que la liste des notifications ;
// - à la déconnexion, l'identifiant est supprimé chez Firebase : le serveur ne peut
//   plus rien envoyer à ce téléphone pour l'ancien compte.
// Android seulement : l'iPhone demande une clé APNs du compte Apple de CNX 4.0.

const _canal = AndroidNotificationChannel(
  'cnx_link',
  'Notifications CNX Link',
  description: 'Messages, requêtes, rendez-vous et annonces de CNX Link.',
  importance: Importance.high,
);

// Message reçu application fermée : Android l'affiche déjà, rien à faire ici,
// mais Firebase exige un point d'entrée de premier niveau.
@pragma('vm:entry-point')
Future<void> recevoirEnArrierePlan(RemoteMessage message) async {
  await Firebase.initializeApp();
  if (message.notification != null) return;

  final notificationsLocales = FlutterLocalNotificationsPlugin();
  await notificationsLocales.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
    ),
  );
  await notificationsLocales
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(_canal);
  await _afficherNotificationLocale(notificationsLocales, message);
}

// À appeler une fois dans main(), avant runApp.
Future<void> initialiserFirebase() async {
  if (defaultTargetPlatform != TargetPlatform.android || kIsWeb) return;
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(recevoirEnArrierePlan);
}

bool get pushDisponible =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android && Firebase.apps.isNotEmpty;

// Lien de l'application porté par un message : mêmes règles que la liste des
// notifications (type de notification et données du serveur), sinon `link` ou `url`.
String? lienDuMessage(Map<String, dynamic> donnees) {
  final type = '${donnees['type'] ?? donnees['notification_type'] ?? ''}';
  // Les données détaillées peuvent arriver en JSON dans un seul champ.
  final imbriquees = donnees['data'] is String ? _json(donnees['data'] as String) : null;
  final formatee = formaterNotification(
    NotificationRecue(
      id: '${donnees['notification_id'] ?? ''}',
      classe: type.split(r'\').last,
      donnees: {...donnees, ...?imbriquees},
      creeLe: null,
    ),
  );
  return formatee.lien;
}

Map<String, dynamic>? _json(String texte) {
  try {
    final valeur = jsonDecode(texte);
    return valeur is Map ? Map<String, dynamic>.from(valeur) : null;
  } on FormatException {
    return null;
  }
}

Future<void> _afficherNotificationLocale(
  FlutterLocalNotificationsPlugin plugin,
  RemoteMessage message,
) async {
  final donnees = message.data;
  final type = '${donnees['type'] ?? donnees['notification_type'] ?? ''}';
  final formatee = formaterNotification(
    NotificationRecue(
      id: '${donnees['notification_id'] ?? ''}',
      classe: type.split(r'\').last,
      donnees: donnees,
      creeLe: null,
    ),
  );
  await plugin.show(
    id: message.messageId.hashCode,
    title: message.notification?.title ?? '${donnees['title'] ?? formatee.titre}',
    body:
        message.notification?.body ??
        '${donnees['body'] ?? donnees['message'] ?? formatee.message}',
    payload: lienDuMessage(donnees),
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        _canal.id,
        _canal.name,
        channelDescription: _canal.description,
        importance: Importance.high,
        priority: Priority.high,
        icon: 'ic_notification',
      ),
    ),
  );
}

class ServicePush {
  ServicePush(this._ref);

  final Ref _ref;
  final _notificationsLocales = FlutterLocalNotificationsPlugin();
  final _abonnements = <StreamSubscription<dynamic>>[];
  bool _pret = false;
  int? _idUtilisateur;

  Dio get _dio => _ref.read(dioProvider);

  // Prépare l'affichage et les appuis, une seule fois.
  Future<void> _preparer() async {
    if (_pret) return;
    _pret = true;
    await _notificationsLocales.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
      onDidReceiveNotificationResponse: (reponse) => _ouvrir(reponse.payload),
    );
    await _notificationsLocales
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_canal);

    _abonnements
      ..add(FirebaseMessaging.onMessage.listen(_afficher))
      ..add(FirebaseMessaging.onMessageOpenedApp.listen((m) => _ouvrir(lienDuMessage(m.data))))
      // Jeton FCM classique, celui qu'envoie le site et que le serveur sait utiliser
      // (register/onRegistered donnent un autre identifiant, pas encore pris en charge).
      // ignore: deprecated_member_use
      ..add(FirebaseMessaging.instance.onTokenRefresh.listen(_envoyerJeton));

    // Application lancée par un appui sur une notification.
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _ouvrir(lienDuMessage(initial.data));
    final lancement = await _notificationsLocales.getNotificationAppLaunchDetails();
    if (lancement?.didNotificationLaunchApp ?? false) {
      _ouvrir(lancement!.notificationResponse?.payload);
    }
  }

  // Connexion d'un compte qui accepte les push : accord du téléphone, puis identifiant envoyé.
  Future<void> demarrer(int idUtilisateur) async {
    if (!pushDisponible) return;
    _idUtilisateur = idUtilisateur;
    await _preparer();
    final accord = await FirebaseMessaging.instance.requestPermission();
    if (accord.authorizationStatus == AuthorizationStatus.denied) return;
    // ignore: deprecated_member_use
    final jeton = await FirebaseMessaging.instance.getToken();
    if (jeton != null) await _envoyerJeton(jeton);
  }

  Future<void> _envoyerJeton(String jeton) async {
    final id = _idUtilisateur;
    if (id == null) return;
    try {
      await _dio.post<dynamic>('/users/$id/fcm-token', data: {'token': jeton});
    } on DioException catch (erreur) {
      // Réessayé à la prochaine ouverture ou au prochain changement d'identifiant.
      debugPrint('Échec de l’enregistrement du jeton push : ${erreur.message}');
    }
  }

  // Déconnexion : l'identifiant est supprimé chez Firebase, il ne vaut plus rien.
  Future<void> arreter() async {
    _idUtilisateur = null;
    if (!pushDisponible) return;
    try {
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
    } on Object {
      // Hors ligne : le serveur gardera un identifiant périmé, sans effet.
    }
  }

  // Accord du compte côté serveur, comme l'interrupteur du site (POST /users/{id}/notification).
  // Activer redemande l'accord du téléphone ; refusé, le compte repasse à « non ».
  Future<Resultat<bool>> changerAccord(int idUtilisateur, bool activer) => appelerApi(() async {
    await _dio.post<dynamic>('/users/$idUtilisateur/notification', data: {'accepted': activer});
    if (!activer) {
      await arreter();
      return false;
    }
    final accord = await FirebaseMessaging.instance.requestPermission();
    if (accord.authorizationStatus == AuthorizationStatus.denied) {
      await _dio.post<dynamic>('/users/$idUtilisateur/notification', data: {'accepted': false});
      return false;
    }
    await demarrer(idUtilisateur);
    return true;
  });

  // Vraie notification de test envoyée par le serveur (POST /push-subscriptions/test).
  Future<Resultat<void>> envoyerTest() => appelerApi(() async {
    final reponse = await _dio.post<dynamic>('/push-subscriptions/test', data: <String, dynamic>{});
    final corps = reponse.data;
    if (corps is Map && corps['status'] != null && corps['status'] != 'success') {
      throw ServeurException(
        '${corps['message'] ?? "Échec de l'envoi de la notification de test."}',
      );
    }
  });

  // Application ouverte : Android n'affiche rien de lui-même, on montre la notification.
  Future<void> _afficher(RemoteMessage message) async {
    _ref.invalidate(nombreNotificationsNonLuesProvider);
    await _afficherNotificationLocale(_notificationsLocales, message);
  }

  // Ouvre l'écran d'une notification ; sans lien, la liste des notifications.
  void _ouvrir(String? lien) {
    _ref.invalidate(nombreNotificationsNonLuesProvider);
    final cible = (lien == null || lien.isEmpty) ? Routes.notifications : lien;
    // Écran de l'application, ou navigateur intégré : jamais une autre application.
    ouvrirLien(_ref.read(routeurProvider), cible, repli: Routes.notifications);
  }

  void liberer() {
    for (final abonnement in _abonnements) {
      abonnement.cancel();
    }
  }
}

final servicePushProvider = Provider<ServicePush>((ref) {
  final service = ServicePush(ref);
  ref.onDispose(service.liberer);
  return service;
});

// Branché à la racine de l'application : démarre le push quand un compte qui
// l'accepte est connecté, l'arrête à la déconnexion.
final pushAutomatiqueProvider = Provider<void>((ref) {
  ref.listen(utilisateurConnecteProvider, (avant, apres) {
    final ancien = avant?.value;
    final nouveau = apres.value;
    if (nouveau != null && nouveau.pushAcceptes && nouveau.id != ancien?.id) {
      ref.read(servicePushProvider).demarrer(nouveau.id);
    } else if (nouveau == null && ancien != null && !apres.isLoading) {
      ref.read(servicePushProvider).arreter();
    }
  }, fireImmediately: true);
});
