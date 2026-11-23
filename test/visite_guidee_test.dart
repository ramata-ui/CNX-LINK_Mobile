import 'package:cnx_mobile/modules/visite_guidee/contenu_visites.dart';
import 'package:cnx_mobile/modules/visite_guidee/modeles_visite.dart';
import 'package:cnx_mobile/modules/visite_guidee/regles_visite.dart';
import 'package:flutter_test/flutter_test.dart';

// Mêmes règles que fonctionnalites/visite-guidee/utilitaires/regles.ts du site.
final _accueil = listeVisites.firstWhere((v) => v.id == idVisiteAccueil);

EnregistrementVisite _enregistrement(StatutVisite statut, {int etape = 0, int version = 1}) =>
    EnregistrementVisite(
      statut: statut,
      etape: etape,
      version: version,
      misAJourLe: DateTime(2026),
    );

void main() {
  test('accueil : bienvenue si jamais vue, reprise une seule fois si interrompue', () {
    expect(
      deciderAccueil(null, _accueil, repriseDejaProposee: false)?.nature,
      NatureAccueil.bienvenue,
    );
    final interrompue = _enregistrement(StatutVisite.enCours, etape: 4);
    final reprise = deciderAccueil(interrompue, _accueil, repriseDejaProposee: false);
    expect(reprise?.nature, NatureAccueil.reprise);
    expect(reprise?.etape, 4);
    expect(deciderAccueil(interrompue, _accueil, repriseDejaProposee: true), isNull);
  });

  test('accueil : terminée ou ignorée, plus jamais proposée', () {
    for (final statut in [StatutVisite.terminee, StatutVisite.ignoree]) {
      expect(deciderAccueil(_enregistrement(statut), _accueil, repriseDejaProposee: false), isNull);
      expect(estReglee(_enregistrement(statut), _accueil), isTrue);
    }
  });

  test('guide d’un écran : invité tant qu’il n’a été ni vu ni ignoré', () {
    final guide = listeVisites.firstWhere((v) => v.id == 'requetes-client');
    expect(doitInviterModule(null, guide), isTrue);
    expect(doitInviterModule(_enregistrement(StatutVisite.ignoree), guide), isFalse);
  });

  test('droits : étapes et guides filtrés selon le rôle', () {
    bool aucun(String _) => false;
    final etapes = etapesAutorisees(_accueil, aucun).map((e) => e.id);
    expect(etapes, containsAll(['barre', 'menu', 'profil', 'parametres', 'visites-guidees']));
    expect(etapes, isNot(contains('pipeline')));
    final ids = visitesDisponibles(listeVisites, aucun).map((v) => v.id);
    expect(ids, containsAll([idVisiteAccueil, 'profil-client', 'parametres-client']));
    expect(ids, isNot(contains('pipeline-client')));
  });

  test('progression relue à l’identique', () {
    final avant = _enregistrement(StatutVisite.enCours, etape: 2);
    final apres = EnregistrementVisite.depuisJson(avant.versJson());
    expect(apres.statut, StatutVisite.enCours);
    expect(apres.etape, 2);
  });
}
