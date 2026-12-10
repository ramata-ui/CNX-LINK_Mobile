import 'package:cnx_mobile/composants/barre_bas.dart';
import 'package:cnx_mobile/noyau/api/exceptions_reseau.dart';
import 'package:cnx_mobile/noyau/api/resultat.dart';
import 'package:cnx_mobile/noyau/format/format_cnx.dart';
import 'package:cnx_mobile/noyau/fournisseurs_noyau.dart';
import 'package:cnx_mobile/noyau/navigation/routeur.dart';
import 'package:cnx_mobile/noyau/session/session.dart';
import 'package:cnx_mobile/noyau/stockage/preferences_locales.dart';
import 'package:cnx_mobile/noyau/stockage/stockage_securise.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Faux stockages : les tests n'ont pas accès au Keystore ni aux préférences du téléphone.
class _FauxStockage extends StockageSecurise {
  _FauxStockage(this.jeton);

  final String? jeton;

  @override
  Future<String?> lireJeton() async => jeton;
}

class _FaussesPreferences implements PreferencesLocales {
  _FaussesPreferences({required this.vue});

  final bool vue;

  @override
  Future<bool> presentationVue() async => vue;

  @override
  Future<void> marquerPresentationVue() async {}

  @override
  Future<bool> resterConnecte() async => true;

  @override
  Future<void> enregistrerResterConnecte(bool valeur) async {}

  @override
  Future<Set<int>> documentsBrandVus(int idUtilisateur) async => {};

  @override
  Future<void> enregistrerDocumentsBrandVus(int idUtilisateur, Set<int> ids) async {}

  @override
  Future<DateTime?> derniereSynchroGoogle(int idUtilisateur) async => null;

  @override
  Future<void> enregistrerSynchroGoogle(int idUtilisateur, DateTime moment) async {}

  @override
  Future<bool> videoAnnonceVue(int idUtilisateur, int idAnnonce) async => false;

  @override
  Future<void> marquerVideoAnnonceVue(int idUtilisateur, int idAnnonce) async {}

  @override
  Future<bool> videoAnnonceIgnoree(int idUtilisateur, int idAnnonce) async => false;

  @override
  Future<void> marquerVideoAnnonceIgnoree(int idUtilisateur, int idAnnonce) async {}
}

Future<void> _lancer(WidgetTester tester, {String? jeton, bool presentationVue = false}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        stockageSecuriseProvider.overrideWithValue(_FauxStockage(jeton)),
        preferencesLocalesProvider.overrideWithValue(_FaussesPreferences(vue: presentationVue)),
      ],
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(routerConfig: ref.watch(routeurProvider)),
      ),
    ),
  );
  // Sphère et vagues de la landing tournent sans fin : on avance du temps minimal
  // du démarrage plus une seconde, au lieu d'attendre la fin des animations.
  final etapes = dureeMinimaleDemarrage.inMilliseconds ~/ 100 + 10;
  for (var i = 0; i < etapes; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('Navigation au démarrage', () {
    testWidgets('première ouverture sans session : présentation', (tester) async {
      await _lancer(tester);
      expect(find.text('Suivant'), findsOneWidget);
      expect(find.text('Passer'), findsOneWidget);
    });

    testWidgets('présentation déjà vue, sans session : connexion', (tester) async {
      await _lancer(tester, presentationVue: true);
      expect(find.text('Se connecter'), findsOneWidget);
    });

    testWidgets('session enregistrée : tableau de bord et barre du bas', (tester) async {
      await _lancer(tester, jeton: 'jeton-test');
      // Accueil façon Facebook : le logo CNX Link à la place du titre.
      expect(find.bySemanticsLabel('CNX Link'), findsOneWidget);
      // Barre du bas façon WhatsApp : chaque icône a son nom en dessous.
      Finder onglet(String nom) =>
          find.descendant(of: find.byType(BarreBas), matching: find.text(nom));
      expect(onglet('Pipeline'), findsOneWidget);
      expect(onglet('Accueil'), findsOneWidget);
    });
  });

  group('FormatCnx', () {
    test('date et heure', () {
      final valeur = DateTime(2026, 11, 3, 9, 5);
      expect(FormatCnx.date(valeur), '03/11/2026');
      expect(FormatCnx.heure(valeur), '09:05');
      expect(FormatCnx.date(null), '—');
    });

    test('durée écoulée', () {
      final maintenant = DateTime(2026, 11, 3, 12);
      expect(
        FormatCnx.depuis(maintenant.subtract(const Duration(minutes: 5)), maintenant: maintenant),
        'il y a 5 min',
      );
      expect(
        FormatCnx.depuis(maintenant.subtract(const Duration(days: 1)), maintenant: maintenant),
        'hier',
      );
    });

    test('initiales', () {
      expect(FormatCnx.initiales('Awa Diallo'), 'AD');
      expect(FormatCnx.initiales('  kevin  '), 'K');
    });
  });

  group('Erreurs réseau', () {
    DioException reponse(int statut, Object donnees) {
      final requete = RequestOptions(path: '/test');
      return DioException(
        requestOptions: requete,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: requete, statusCode: statut, data: donnees),
      );
    }

    test('erreur 422 de Laravel avec erreurs par champ', () {
      final erreur = convertirErreurDio(
        reponse(422, {
          'message': 'Données invalides.',
          'errors': {
            'email': ['Adresse e-mail invalide.'],
          },
        }),
      );
      expect(erreur, isA<ValidationException>());
      expect((erreur as ValidationException).erreursChamps['email'], 'Adresse e-mail invalide.');
    });

    test('pas de réseau', () {
      final erreur = convertirErreurDio(
        DioException(
          requestOptions: RequestOptions(path: '/test'),
          type: DioExceptionType.connectionError,
        ),
      );
      expect(erreur, isA<SansConnexionException>());
    });

    test('réponse illisible : pas prise pour une coupure de réseau', () {
      final erreur = convertirErreurDio(
        DioException(
          requestOptions: RequestOptions(path: '/forgot-password'),
          error: const FormatException('corps illisible'),
        ),
      );
      expect(erreur, isA<ServeurException>());
      expect(erreur, isNot(isA<SansConnexionException>()));
    });
  });
}
