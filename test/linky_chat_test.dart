import 'package:cnx_mobile/modules/linky/modeles_linky.dart';
import 'package:cnx_mobile/modules/linky/regles_linky.dart';
import 'package:cnx_mobile/noyau/navigation/routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('écran envoyé à Linky : adresse du site web correspondante', () {
    expect(ecranWebDe(Routes.tableauDeBord), '/user/dashboard');
    expect(ecranWebDe('/pipeline/12'), '/user/projets/12');
    expect(ecranWebDe('/requetes?onglet=attente'), '/user/requests?tab=attente');
    expect(ecranWebDe(Routes.securite), '/user/settings/notifications');
  });

  test("lien d'une réponse ramené à l'écran de l'application", () {
    expect(routeAppDe('https://cnxlink.cnx4-0.com/user/projets/7'), '/pipeline/7');
    expect(routeAppDe('/user/requests'), Routes.requetes);
    expect(routeAppDe('/user'), Routes.mesDemandes);
    expect(routeAppDe('https://www.cnx4-0.com/contact'), isNull);
    expect(nomLien('https://cnxlink.cnx4-0.com/user/rdv'), 'Rendez-vous');
    expect(nomLien('https://www.cnx4-0.com/contact'), 'cnx4-0.com');
  });

  test('questions de départ : selon l’écran et seulement avec le privilège', () {
    final sansDroit = questionsLinky(Routes.requetes, (_) => false);
    expect(sansDroit.map((q) => q.texte), [
      'Comment contacter le support ?',
      'Où trouver la documentation ?',
    ]);
    final avecDroits = questionsLinky(Routes.requetes, (_) => true);
    expect(avecDroits, hasLength(5));
    expect(avecDroits.first.texte, 'Comment créer une nouvelle requête ?');
  });

  test('historique : sans les erreurs, 20 tours au plus', () {
    final maintenant = DateTime(2026, 11, 10);
    final messages = [
      for (var i = 0; i < 25; i++)
        MessageLinky(
          role: i.isEven ? RoleMessageLinky.utilisateur : RoleMessageLinky.assistant,
          contenu: 'm$i',
          heure: maintenant,
        ),
      MessageLinky(
        role: RoleMessageLinky.assistant,
        contenu: 'erreur',
        heure: maintenant,
        estErreur: true,
      ),
    ];
    final historique = versHistorique(messages);
    expect(historique, hasLength(20));
    expect(historique.last, {'role': 'user', 'content': 'm24'});
    expect(historique.first['content'], 'm5');
  });
}
