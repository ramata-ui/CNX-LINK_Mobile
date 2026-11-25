import 'routes.dart';

// Adresses du site web CNX LINK ramenées à l'écran correspondant de
// l'application : un lien vers le site ne doit jamais ouvrir le navigateur.

final _protocoleWeb = RegExp(r'^https?://', caseSensitive: false);

bool estAdresseWeb(String lien) => _protocoleWeb.hasMatch(lien.trim());

// Site CNX (cnxlink.cnx4-0.com, préproduction, etc.).
bool estSiteCnx(Uri adresse) => adresse.host.toLowerCase().endsWith('cnx4-0.com');

// Écran de l'application pour une adresse ou un chemin du site.
// Une adresse d'un autre site est rendue telle quelle ; un chemin du site sans
// équivalent dans l'application donne null.
String? routeDepuisAdresseWeb(String brut) {
  final lien = brut.trim();
  var chemin = lien;
  if (estAdresseWeb(lien)) {
    final adresse = Uri.tryParse(lien);
    if (adresse == null || !estSiteCnx(adresse)) return lien;
    chemin = adresse.path;
  }
  final morceaux = chemin.split('?').first.split('/').where((m) => m.isNotEmpty).toList();
  // Espace utilisateur (/user/…) ou de gestion (/dashboard/…) : même écran côté application.
  if (morceaux.isNotEmpty && (morceaux.first == 'user' || morceaux.first == 'dashboard')) {
    morceaux.removeAt(0);
  } else if (!estAdresseWeb(lien)) {
    return null;
  }
  final module = morceaux.isEmpty ? '' : morceaux.first;
  final id = morceaux.length > 1 ? int.tryParse(morceaux[1]) : null;
  return _routeDuModule(module, id);
}

String? _routeDuModule(String module, int? id) => switch (module) {
  'projets' => id == null ? Routes.pipeline : Routes.versFicheProjet(id),
  'announcements' || 'spots' => id == null ? Routes.annonces : Routes.versDetailAnnonce(id),
  'requests' || 'requetes' => id == null ? Routes.requetes : Routes.versConversation(id),
  'rdv' => id == null ? Routes.rendezVous : Routes.versDetailRendezVous(id),
  'mediatech' || 'documents' => Routes.documents,
  'cnx-brand' => Routes.cnxBrand,
  'notifications' => Routes.notifications,
  'documentation' => Routes.documentation,
  '' => Routes.tableauDeBord,
  _ => null,
};
