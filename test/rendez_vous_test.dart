import 'package:cnx_mobile/modules/rendez_vous/modeles_rendez_vous.dart';
import 'package:cnx_mobile/modules/rendez_vous/regles_rendez_vous.dart';
import 'package:cnx_mobile/noyau/session/utilisateur.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const moi = 7;
  final utilisateur = Utilisateur.depuisJson({
    'id': moi,
    'email': 'moi@cnx.test',
    'status': 'client',
    'permissions': [],
  });
  final maintenant = DateTime(2026, 11, 4, 10);

  RendezVous rendezVous(Map<String, dynamic> champs) => RendezVous.depuisJson({
    'id': 1,
    'title': 'Point projet',
    'kind': 'client',
    'status': 'pending',
    'start_at': '2026-11-05T09:00:00',
    'end_at': '2026-11-05T09:30:00',
    'location_type': 'online',
    'online_provider': 'livekit',
    'created_by': 2,
    ...champs,
  });

  test('lecture : invité avec compte, couverture et lieu', () {
    final lu = rendezVous({
      'cover_image_path': 'appointments/couverture.jpg',
      'principal_invitee_id': 10,
      'invitees': [
        {
          'id': 10,
          'user_id': moi,
          'response_status': 'pending',
          'user': {'id': moi, 'full_name': 'Moi Client', 'email': 'moi@cnx.test'},
        },
      ],
    });
    expect(lu.invitePrincipal!.nomAffiche, 'Moi Client');
    expect(lu.adresseCouverture, endsWith('/storage/appointments/couverture.jpg'));
    expect(libelleLieu(lu), 'Visio CNX-LINK');
    expect(
      libelleLieu(
        rendezVous({'location_type': 'physical', 'physical_address': 'Libreville'}),
        avecAdresse: true,
      ),
      'Libreville',
    );
    expect(monInvitation(lu, utilisateur)?.id, 10);
  });

  test("invitation par e-mail retrouvée avant d'avoir un compte", () {
    final lu = rendezVous({
      'invitees': [
        {'id': 11, 'user_id': null, 'email': 'MOI@cnx.test', 'response_status': 'pending'},
      ],
    });
    expect(monInvitation(lu, utilisateur)?.id, 11);
    expect(estVisiblePour(lu, moi), isFalse);
  });

  test('période : « À venir » garde le rendez-vous en cours', () {
    final enCours = rendezVous({
      'start_at': '2026-11-04T09:45:00',
      'end_at': '2026-11-04T10:15:00',
    });
    expect(correspondALaPeriode(enCours, PeriodeRendezVous.aVenir, maintenant: maintenant), isTrue);
    expect(
      correspondALaPeriode(enCours, PeriodeRendezVous.aujourdhui, maintenant: maintenant),
      isTrue,
    );
    expect(
      correspondALaPeriode(enCours, PeriodeRendezVous.passes, maintenant: maintenant),
      isFalse,
    );
  });

  test('demande client : en attente du cabinet, puis date fixée à accepter', () {
    final demande = rendezVous({'created_by': moi});
    final etat = EtatDemande.de(demande, moi);
    expect(etat.estDemandeClient, isTrue);
    expect(etat.estDemandeEnAttente, isTrue);
    expect(etat.estEnAttenteClient, isFalse);

    final dateFixee = EtatDemande.de(
      rendezVous({'created_by': moi, 'approved_at': '2026-11-04T08:00:00'}),
      moi,
    );
    expect(dateFixee.estDateFixee, isTrue);
    expect(dateFixee.estEnAttenteClient, isTrue);

    // Proposé par le cabinet (créateur interne connu de l'annuaire).
    final proposition = EtatDemande.de(
      rendezVous({'created_by': 2}),
      moi,
      idsConnus: {2},
      idsInternes: {2},
    );
    expect(proposition.estDemandeClient, isFalse);
    expect(proposition.estEnAttenteClient, isTrue);
  });

  test("visio : ouverte une minute avant l'heure, jusqu'à la fin", () {
    final confirme = rendezVous({
      'status': 'confirmed',
      'start_at': '2026-11-04T10:00:30',
      'end_at': '2026-11-04T10:30:00',
    });
    expect(estJoignable(confirme, maintenant: maintenant), isTrue);
    expect(estJoignable(confirme, maintenant: DateTime(2026, 11, 4, 9, 58)), isFalse);
    expect(estJoignable(confirme, maintenant: DateTime(2026, 11, 4, 10, 31)), isFalse);
    final meetSansLien = rendezVous({
      'status': 'confirmed',
      'online_provider': 'google_meet',
      'start_at': '2026-11-04T09:50:00',
      'end_at': '2026-11-04T10:30:00',
    });
    expect(estJoignable(meetSansLien, maintenant: maintenant), isFalse);
    expect(libelleOuverture(DateTime(2026, 11, 4, 14, 30), maintenant: maintenant), 'à 14h30');
    expect(
      libelleOuverture(DateTime(2026, 11, 21, 9, 5), maintenant: maintenant),
      'le 21/11 à 09h05',
    );
  });

  test('créneaux : complets, passés et déjà réservés écartés, regroupés par jour', () {
    InstanceCreneau creneau(String debut, {bool disponible = true}) => InstanceCreneau.depuisJson({
      'slot_id': 3,
      'start_at': debut,
      'end_at': debut,
      'available': disponible,
    });
    final jours = creneauxParJour(
      [
        creneau('2026-11-05T09:00:00'),
        creneau('2026-11-05T10:00:00', disponible: false),
        creneau('2026-11-05T11:00:00'),
        creneau('2026-11-06T09:00:00'),
        creneau('2026-11-04T08:00:00'),
      ],
      debutsExclus: {DateTime(2026, 11, 5, 11)},
      maintenant: maintenant,
    );
    expect(jours.keys, [DateTime(2026, 11, 5), DateTime(2026, 11, 6)]);
    expect(jours[DateTime(2026, 11, 5)]!.map((c) => c.debut.hour), [9]);
  });

  test('rappels : seulement à 24 h ou plus, libellés lisibles', () {
    expect(sontRappelsPermis(DateTime(2026, 11, 5, 10), maintenant: maintenant), isTrue);
    expect(sontRappelsPermis(DateTime(2026, 11, 5, 9), maintenant: maintenant), isFalse);
    expect(rappelsRapides.map(libelleRappel), ['1 jour avant', '1 heure avant', '15 min avant']);
  });

  test("annuaire : noms, cabinet par l'audience ou le statut, approbateur lu", () {
    final annuaire = AnnuaireRendezVous.depuisComptes([
      {'id': 1, 'full_name': 'Awa Admin', 'email': 'awa@cnx.test', 'audience': 'admin'},
      {
        'id': 2,
        'first_name': 'Jean',
        'last_name': 'Client',
        'email': 'jean@client.test',
        'status': 'client',
      },
      {'id': 3, 'full_name': 'Sam Support', 'status': 'support'},
      {'full_name': 'Sans id'},
    ]);
    expect(annuaire.connus, {1, 2, 3});
    expect(annuaire.internes, {1, 3});
    expect(annuaire.personnes[2]?.nom, 'Jean Client');
    final rdv = RendezVous.depuisJson({
      'id': 9,
      'start_at': '2026-11-20T10:00:00Z',
      'approved_by': 1,
    });
    expect(rdv.approuvePar, 1);
  });

  test('fiche sans invitees : les invités déjà connus sont gardés', () {
    const connu = InviteRendezVous(id: 4, reponse: 'accepted', idUtilisateur: 2);
    final sans = RendezVous.depuisJson(
      {'id': 9, 'start_at': '2026-11-20T10:00:00Z'},
      invitesConnus: [connu],
    );
    expect(sans.invites.single.id, 4);
    final avec = RendezVous.depuisJson(
      {'id': 9, 'start_at': '2026-11-20T10:00:00Z', 'invitees': []},
      invitesConnus: [connu],
    );
    expect(avec.invites, isEmpty);
  });

  group('historique', () {
    test('passés, et terminés avant leur heure de fin', () {
      final passe = rendezVous({'end_at': '2026-11-03T09:30:00'});
      final termineEnAvance = rendezVous({'status': 'completed'});
      final aVenir = rendezVous({});
      expect(estDansHistorique(passe, maintenant: maintenant), isTrue);
      expect(estDansHistorique(termineEnAvance, maintenant: maintenant), isTrue);
      expect(estDansHistorique(aVenir, maintenant: maintenant), isFalse);
    });

    test('filtre de statut, comme le site web', () {
      final termine = rendezVous({'status': 'completed'});
      final annule = rendezVous({'status': 'cancelled'});
      final nonCloture = rendezVous({'status': 'confirmed'});
      expect(correspondAuFiltreHistorique(termine, FiltreHistorique.termines), isTrue);
      expect(correspondAuFiltreHistorique(annule, FiltreHistorique.annules), isTrue);
      expect(correspondAuFiltreHistorique(nonCloture, FiltreHistorique.nonClotures), isTrue);
      expect(correspondAuFiltreHistorique(termine, FiltreHistorique.nonClotures), isFalse);
      expect(correspondAuFiltreHistorique(annule, FiltreHistorique.tous), isTrue);
    });

    test('recherche par objet, projet ou membre, sans accents', () {
      final r = rendezVous({
        'title': 'Revue des écarts',
        'organizer': {'full_name': 'Awa Ndiaye'},
        'project': {'id': 3, 'name': 'Portail RH'},
        'invitees': [
          {'id': 1, 'response_status': 'accepted', 'name': 'Kévin Mba'},
        ],
      });
      expect(membresRendezVous(r), ['Awa Ndiaye', 'Kévin Mba']);
      expect(correspondALaRechercheHistorique(r, 'ecarts'), isTrue);
      expect(correspondALaRechercheHistorique(r, 'portail'), isTrue);
      expect(correspondALaRechercheHistorique(r, 'kevin'), isTrue);
      expect(correspondALaRechercheHistorique(r, 'inconnu'), isFalse);
      expect(correspondALaRechercheHistorique(r, '  '), isTrue);
    });
  });

  test('Google Meet indisponible sans agenda connecté chez l’organisateur', () {
    bool indispo(int? id, Map<int, bool>? agendas, {String outil = 'google_meet'}) =>
        estMeetIndisponible(enLigne: true, outilVisio: outil, idOrganisateur: id, agendas: agendas);
    expect(indispo(5, {5: false, 6: true}), isTrue);
    expect(indispo(6, {5: false, 6: true}), isFalse);
    expect(indispo(null, {5: false, 6: false}), isTrue);
    expect(indispo(null, {5: false, 6: true}), isFalse);
    expect(indispo(5, null), isFalse);
    expect(indispo(5, {5: false}, outil: 'livekit'), isFalse);
  });
}
