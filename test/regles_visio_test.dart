import 'package:cnx_mobile/modules/rendez_vous/modeles_rendez_vous.dart';
import 'package:cnx_mobile/modules/rendez_vous/regles_visio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const annuaire = AnnuaireRendezVous(
    personnes: {
      7: PersonneAnnuaire(id: 7, nom: 'Awa Diallo', email: 'awa@cnx.test', estInterne: true),
    },
  );
  const invites = [
    InviteRendezVous(id: 31, reponse: 'accepted', idUtilisateur: 9, nom: 'Paul Martin'),
  ];

  RendezVous rdv({int? organisateur, int? createur}) => RendezVous(
    id: 1,
    titre: 'Point',
    type: 'client',
    statut: 'confirmed',
    debut: DateTime(2026, 12, 1, 10),
    fin: DateTime(2026, 12, 1, 11),
    typeLieu: 'online',
    idOrganisateur: organisateur,
    idCreateur: createur,
  );

  group('Compte d’un participant de la visio', () {
    test('identité finissant par l’id d’un compte de l’annuaire', () {
      expect(
        idCompteParticipant(
          identite: 'user-7',
          nom: 'Awa Diallo',
          annuaire: annuaire,
          invites: invites,
        ),
        7,
      );
    });

    test('identité finissant par l’id d’une invitation : le compte invité', () {
      expect(
        idCompteParticipant(
          identite: 'invitee-31',
          nom: 'Paul Martin',
          annuaire: annuaire,
          invites: invites,
        ),
        9,
      );
    });

    test('invité sans compte : aucun', () {
      expect(
        idCompteParticipant(
          identite: 'guest-abc',
          nom: 'Inconnu',
          annuaire: annuaire,
          invites: invites,
        ),
        isNull,
      );
    });
  });

  group('Droits dans la salle', () {
    test('l’organisateur anime et invite', () {
      final droits = DroitsSalleVisio.de(
        rendezVous: rdv(organisateur: 5),
        idUtilisateur: 5,
        idCoAnimateur: null,
        peutGerer: false,
        aDroitEnregistrer: false,
        estDuCabinet: false,
      );
      expect(droits.estOrganisateur, isTrue);
      expect(droits.peutAnimer, isTrue);
      expect(droits.peutInviter, isTrue);
      expect(droits.peutEnregistrer, isFalse);
    });

    test('le co-animateur anime sans être organisateur', () {
      final droits = DroitsSalleVisio.de(
        rendezVous: rdv(organisateur: 5),
        idUtilisateur: 8,
        idCoAnimateur: 8,
        peutGerer: false,
        aDroitEnregistrer: true,
        estDuCabinet: false,
      );
      expect(droits.estOrganisateur, isFalse);
      expect(droits.peutAnimer, isTrue);
      expect(droits.peutInviter, isFalse);
      expect(droits.peutEnregistrer, isTrue);
    });
  });

  test('compte à rebours de fin', () {
    expect(compteAReboursVisio(const Duration(seconds: 67)), '1:07');
    expect(compteAReboursVisio(const Duration(seconds: -3)), '0:00');
  });
}
