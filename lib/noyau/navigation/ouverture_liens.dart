import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'liens_web.dart';
import 'routes.dart';

// Ouverture d'un lien sans quitter CNX Link : un écran de l'application quand
// il en existe un, sinon un navigateur intégré à l'application (onglet
// personnalisé), jamais une autre application.

const _onglets = {
  Routes.pipeline,
  Routes.documents,
  Routes.rendezVous,
  Routes.profil,
  Routes.tableauDeBord,
};

// Les onglets de la barre du bas s'ouvrent avec go, les autres pages par-dessus.
void allerVersEcran(GoRouter routeur, String chemin) {
  _onglets.contains(Uri.parse(chemin).path) ? routeur.go(chemin) : routeur.push(chemin);
}

// Page web ouverte dans le navigateur intégré. Faux si elle n'a pas pu s'ouvrir.
Future<bool> ouvrirPageWeb(String adresse) async {
  final uri = Uri.tryParse(adresse.trim());
  if (uri == null) return false;
  return launchUrl(uri, mode: LaunchMode.inAppBrowserView);
}

// Lien quelconque (chemin de l'application, adresse du site CNX ou d'un autre site).
// Une adresse du site sans écran équivalent ouvre `repli` dans l'application.
Future<void> ouvrirLien(
  GoRouter routeur,
  String lien, {
  String repli = Routes.tableauDeBord,
}) async {
  final route = routeDepuisAdresseWeb(lien);
  if (route == null) {
    allerVersEcran(routeur, estAdresseWeb(lien) ? repli : lien);
  } else if (estAdresseWeb(route)) {
    await ouvrirPageWeb(route);
  } else {
    allerVersEcran(routeur, route);
  }
}
