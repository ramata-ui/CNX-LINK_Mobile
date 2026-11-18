import 'package:cnx_mobile/noyau/navigation/liens_web.dart';
import 'package:cnx_mobile/noyau/navigation/routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('adresse du site : écran de l’application, avec ou sans /user', () {
    const site = 'https://cnxlink.cnx4-0.com';
    expect(routeDepuisAdresseWeb('$site/user/announcements/3'), Routes.versDetailAnnonce(3));
    expect(routeDepuisAdresseWeb('$site/dashboard/requests/8'), Routes.versConversation(8));
    expect(routeDepuisAdresseWeb('$site/announcements/5'), Routes.versDetailAnnonce(5));
    expect(routeDepuisAdresseWeb('$site/user/rdv'), Routes.rendezVous);
    expect(routeDepuisAdresseWeb('$site/'), Routes.tableauDeBord);
  });

  test('page du site sans équivalent : null, jamais le navigateur', () {
    expect(routeDepuisAdresseWeb('https://cnxlink.cnx4-0.com/user/inconnu'), isNull);
  });

  test('autre site : adresse rendue telle quelle', () {
    expect(routeDepuisAdresseWeb('https://exemple.org/page'), 'https://exemple.org/page');
  });

  test('chemin du site sans domaine', () {
    expect(routeDepuisAdresseWeb('/user/projets/12'), Routes.versFicheProjet(12));
    expect(routeDepuisAdresseWeb('/pipeline/12'), isNull);
  });
}
