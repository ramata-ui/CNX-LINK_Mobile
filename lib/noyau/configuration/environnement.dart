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
}
