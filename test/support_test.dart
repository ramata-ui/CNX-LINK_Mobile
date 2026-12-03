import 'package:cnx_mobile/modules/support/modeles_support.dart';
import 'package:cnx_mobile/modules/support/regles_support.dart';
import 'package:cnx_mobile/noyau/session/privileges.dart';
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

  RequeteSupport requete(Map<String, dynamic> champs) => RequeteSupport.depuisJson({
    'id': 1,
    'subject': 'Accès',
    'status': 'pending',
    'ticket_number': 'REQ-1',
    'creator': {'id': moi, 'full_name': 'Moi'},
    ...champs,
  });

  test('messagerie : interlocuteur comme le site web', () {
    final recue = requete({
      'creator': {'id': 20, 'full_name': 'Roger LAURENT'},
    });
    expect(interlocuteurRequete(recue, utilisateur), 'Roger LAURENT');

    final avecAgent = requete({
      'assigned_agent': {'id': 30, 'full_name': 'Jessica'},
    });
    expect(interlocuteurRequete(avecAgent, utilisateur), 'Jessica');

    final equipe = requete({
      'recipients': [
        {'id': 31, 'full_name': 'Équipe CNX4-0'},
        {'id': 32, 'full_name': 'Équipe CNX4-0'},
      ],
    });
    expect(interlocuteurRequete(equipe, utilisateur), 'Équipe CNX4-0');
  });

  test('menu ⋮ : sa requête traitée se rouvre, ne s’annule plus', () {
    final traitee = actionsRequete(requete({'status': 'treated'}), utilisateur);
    expect(traitee.rouvrir, isTrue);
    expect(traitee.annuler, isFalse);
    expect(traitee.moderer, isFalse);

    // Une requête reçue en attente s'approuve ou se rejette, elle ne s'annule pas.
    final recue = actionsRequete(
      requete({
        'creator': {'id': 20, 'full_name': 'Roger'},
        'recipients': [
          {'id': moi, 'full_name': 'Moi'},
        ],
      }),
      utilisateur,
    );
    expect(recue.moderer, isTrue);
    expect(recue.annuler, isFalse);
    expect(recue.rouvrir, isFalse);
  });

  test('messagerie : photo du demandeur, jamais celle d’une équipe masquée', () {
    expect(
      vraiePhoto(chemin: 'profile-photos/a.jpg', adresse: 'https://x/b.jpg'),
      'profile-photos/a.jpg',
    );
    expect(vraiePhoto(adresse: 'https://ui-avatars.com/api/?name=A'), isNull);
    expect(vraiePhoto(adresse: 'https://cnx.test/storage/c.jpg'), 'https://cnx.test/storage/c.jpg');

    final recue = requete({
      'creator': {'id': 20, 'full_name': 'Roger LAURENT'},
    });
    expect(idPhotoInterlocuteur(recue, utilisateur), 20);

    final equipe = requete({
      'recipients': [
        {'id': 31, 'full_name': 'Équipe CNX4-0'},
      ],
    });
    expect(idPhotoInterlocuteur(equipe, utilisateur), isNull);
  });

  test('messagerie : date de la ligne (heure, Hier, jour, date)', () {
    final maintenant = DateTime(2026, 11, 26, 15);
    expect(dateListeRequete(DateTime(2026, 11, 26, 9, 5), maintenant: maintenant), '09:05');
    expect(dateListeRequete(DateTime(2026, 11, 25, 9), maintenant: maintenant), 'Hier');
    expect(dateListeRequete(DateTime(2026, 11, 3), maintenant: maintenant), '03/11/2026');
    expect(dateListeRequete(null), '');
  });

  test('requête : description sans HTML, type, priorité et auteur supprimé', () {
    final lue = requete({
      'description': '<p>Bonjour &amp; merci</p>',
      'support_type': {'id': 3, 'code': 'ACCES', 'label': 'Accès plateforme'},
      'priority': 'haute',
      'priority_label': 'Haute',
      'creator': null,
      'creator_id': 12,
    });
    expect(lue.description, 'Bonjour & merci');
    expect(lue.type, 'Accès plateforme');
    expect(lue.libellePriorite, 'Haute');
    expect(lue.auteur.nom, 'Utilisateur supprimé');
    expect(lue.destinataires, isNull);
  });

  test('pièces jointes : Drive, commentaire porteur puis routes par nom', () {
    final lue = requete({'attachment_path': 'requests/plan%20final.pdf'});
    expect(lue.piecesJointes.single.nomAffiche, 'plan final.pdf');
    expect(lue.piecesJointes.single.adresses, [
      '/requests/attachment/plan%20final.pdf',
      '/download-document/plan%20final.pdf',
    ]);

    final commentaire = CommentaireRequete.depuisJson({
      'id': 40,
      'description': 'Voici le fichier',
      'user': {'id': 9, 'full_name': 'Kevin'},
      'attachments': [
        {'document_id': 15, 'name': 'note.docx', 'url': 'docs/note.docx'},
      ],
    });
    expect(commentaire.nomAuteur, 'Kevin');
    expect(commentaire.idAuteur, 9);
    expect(commentaire.pieceJointe!.adresses, [
      '/documents/15/download',
      '/request-comments/40/download',
      '/requests/attachment/note.docx',
    ]);
  });

  test("commentaire sans auteur : signé par l'équipe CNX Link", () {
    final commentaire = CommentaireRequete.depuisJson({'id': 1, 'description': 'Pris en compte'});
    expect(commentaire.nomAuteur, 'Équipe CNX Link');
    expect(commentaire.idAuteur, isNull);
    expect(commentaire.pieceJointe, isNull);
  });

  test('onglets : soumises, reçues, en attente et CNXONE', () {
    final droits = DroitsSupport.de(utilisateur);
    final mienne = requete({'id': 1});
    final recue = requete({
      'id': 2,
      'creator': {'id': 3, 'full_name': 'Awa'},
      'recipients': [
        {'id': moi, 'full_name': 'Moi'},
      ],
    });
    final autre = requete({
      'id': 3,
      'creator': {'id': 3, 'full_name': 'Awa'},
      'recipients': [
        {'id': 4, 'full_name': 'Marc'},
      ],
    });
    final cnxone = requete({'id': 4, 'source': 'cnxone'});

    final classees = classerRequetes([mienne, recue, autre, cnxone], utilisateur, droits);
    expect(classees[OngletRequetes.soumises]!.map((r) => r.id), [1]);
    expect(classees[OngletRequetes.recues]!.map((r) => r.id), [2]);
    expect(classees[OngletRequetes.attente]!.map((r) => r.id), [2]);
    expect(classees[OngletRequetes.cnxone]!.map((r) => r.id), [4]);
    expect(estRecue(recue, utilisateur, estMembreEntreprise: false), isTrue);
    expect(estRecue(cnxone, utilisateur, estMembreEntreprise: false), isFalse);
  });

  test('annulation possible dans les six heures, en attente seulement', () {
    final maintenant = DateTime(2026, 11, 3, 12);
    expect(
      peutEtreAnnulee(requete({'created_at': '2026-11-03T08:00:00'}), maintenant: maintenant),
      isTrue,
    );
    expect(
      peutEtreAnnulee(requete({'created_at': '2026-11-03T05:00:00'}), maintenant: maintenant),
      isFalse,
    );
    expect(
      peutEtreAnnulee(
        requete({'created_at': '2026-11-03T11:00:00', 'status': 'approved'}),
        maintenant: maintenant,
      ),
      isFalse,
    );
  });

  test('suivi : traitée donc approuvée, rejetée toute marquée, annulée vide', () {
    final traitee = requete({
      'status': 'treated',
      'cycle': {
        'is_open': true,
        'status': 'treated',
        'assigned_agent': {'id': 2, 'name': 'Équipe CNX'},
      },
    });
    final etapes = etapesSuivi(traitee, recue: false);
    expect(etapes.map((e) => e.faite), [true, true, true, true]);
    expect(etapes[1].libelle, 'Prise en charge');
    // Nom masqué par le serveur : pas affiché sous l'étape.
    expect(etapes[1].precision, isNull);

    expect(etapesSuivi(requete({'status': 'rejected'}), recue: true).every((e) => e.faite), isTrue);
    expect(
      etapesSuivi(requete({'status': 'cancelled'}), recue: false).any((e) => e.faite),
      isFalse,
    );
  });

  test('motif du rejet : dernier commentaire qui en parle', () {
    final commentaires = [
      CommentaireRequete.depuisJson({'id': 1, 'description': 'Bonjour'}),
      CommentaireRequete.depuisJson({'id': 2, 'description': 'Motif : hors périmètre'}),
    ];
    expect(motifRejet('rejected', commentaires), 'Motif : hors périmètre');
    expect(motifRejet('pending', commentaires), isNull);
  });

  test('prise en charge : assigned_to_me tranche, sinon agent nommé', () {
    final aMoi = requete({
      'assigned_to_me': true,
      'assigned_agent': {'id': 2, 'first_name': 'Kevin'},
    });
    expect(priseEnCharge(aMoi, moi).etat, PriseEnCharge.moi);
    final collegue = requete({
      'assigned_agent': {'id': 2, 'first_name': 'Awa', 'last_name': 'Diallo'},
    });
    expect(priseEnCharge(collegue, moi), (etat: PriseEnCharge.autre, nom: 'Awa Diallo'));
    expect(priseEnCharge(requete({}), moi).etat, PriseEnCharge.personne);
  });

  test('catalogue : domaines puis plateformes puis catégories, sans « Parler à un expert »', () {
    final catalogue = ordonnerCatalogue([
      CategorieSupport.depuisJson({
        'id': 1,
        'label': 'Classique',
        'source': 'custom',
        'types': [
          {'id': 10, 'code': 'B', 'label': 'Bug', 'display_order': 2},
          {'id': 11, 'code': 'E', 'label': 'Parler à un expert'},
          {'id': 12, 'code': 'Q', 'label': 'Question', 'display_order': 1},
        ],
      }),
      CategorieSupport.depuisJson({
        'id': 2,
        'label': 'Domaines',
        'source': 'capability_domain',
        'types': [],
      }),
    ]);
    expect(catalogue.map((c) => c.id), [2, 1]);
    expect(catalogue.last.types.map((t) => t.libelle), ['Question', 'Bug']);
    expect(
      estTypeProjet(
        TypeSupport.depuisJson({'id': 1, 'code': 'PROJET_TACHE', 'label': 'Projet/Tâche'}),
      ),
      isTrue,
    );
    expect(estPrioriteRetiree('Planifiée / Non urgente'), isTrue);
  });

  test('requête créée : identifiant lu dans data.id ou id, comme le site', () {
    expect(
      idRequeteCreee({
        'data': {'id': 42},
      }),
      42,
    );
    expect(idRequeteCreee({'id': '7'}), 7);
    expect(idRequeteCreee({'status': 'success'}), isNull);
    expect(idRequeteCreee(null), isNull);
  });

  test('messagerie : la requête ouvre la conversation, sous-titre selon le statut', () {
    final avecFichiers = requete({
      'description': '<p>Le site ne répond plus</p>',
      'created_at': '2026-11-01T10:00:00',
      'attachments': [
        {'id': 5, 'name': 'capture.png', 'url': 'requests/capture.png'},
        {'id': 6, 'name': 'journal.txt', 'url': 'requests/journal.txt'},
      ],
    });
    final initiaux = messagesInitiaux(avecFichiers);
    expect(initiaux.map((m) => m.texte), ['Le site ne répond plus', '']);
    expect(initiaux.map((m) => m.pieceJointe!.nomAffiche), ['capture.png', 'journal.txt']);
    expect(initiaux.first.idAuteur, moi);
    expect(messagesInitiaux(requete({})), isEmpty);

    final maintenant = DateTime(2026, 11, 3, 10);
    expect(sousTitreRequete(avecFichiers, maintenant: maintenant), 'Ouverte il y a 2 jours');
    expect(
      sousTitreRequete(
        requete({'status': 'treated', 'updated_at': '2026-11-02T09:00:00'}),
        maintenant: maintenant,
      ),
      'Clôturée le 02/11/2026',
    );
  });

  test("messagerie : le détail est un parent obligatoire pour un membre d'entreprise", () {
    final collaborateur = Utilisateur.depuisJson({
      'id': moi,
      'enterprise_role': {'name': 'Collaborateur', 'enterprise_id': 4},
      'permissions': ['client.support', 'client.support.messages', 'client.support.messages.send'],
    });
    expect(collaborateur.peut('client.support.messages.send'), isFalse);

    final avecDetail = Utilisateur.depuisJson({
      'id': moi,
      'enterprise_role': {'name': 'Collaborateur', 'enterprise_id': 4},
      'permissions': [
        'client.support',
        'client.support.detail',
        'client.support.messages',
        'client.support.messages.send',
      ],
    });
    expect(avecDetail.peut('client.support.messages.send'), isTrue);
  });
}
