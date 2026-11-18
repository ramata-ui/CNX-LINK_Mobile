// Configuration par environnement : l'adresse de l'API n'est écrite qu'ici.
//
// Pour viser un autre serveur :
// flutter run --dart-define=URL_API=https://autre-serveur/api/v1
abstract final class Environnement {
  // Préproduction par défaut, jamais la production pendant le développement.
  static const String urlApi = String.fromEnvironment(
    'URL_API',
    defaultValue: 'https://cnxlinkapidoc.cnx4-0.com/api/v1',
  );

  // Adresse de retour du portail unique CNX LINK → CNX ONE (côté CNX ONE), la même
  // que CNXONE_OAUTH_REDIRECT_URI du serveur. À fournir au lancement :
  // flutter run --dart-define=CNXONE_REDIRECT_URI=https://…
  static const String urlRetourCnxOne = String.fromEnvironment('CNXONE_REDIRECT_URI');

  // Fichiers déposés (photos, images de projet, pièces jointes) : même serveur, /storage/ au lieu de /api/v1.
  static String get urlStockage => Uri.parse(urlApi).replace(path: '/storage/').toString();

  // Adresse complète d'un fichier à partir du chemin renvoyé par l'API.
  static String urlFichier(String chemin) => chemin.startsWith('http')
      ? chemin
      : '$urlStockage${chemin.replaceFirst(RegExp('^/?(storage/)?'), '')}';
}
