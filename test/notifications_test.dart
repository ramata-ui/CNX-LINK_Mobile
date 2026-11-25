import 'package:cnx_mobile/modules/notifications/modeles_notifications.dart';
import 'package:cnx_mobile/modules/notifications/type_notification.dart';
import 'package:cnx_mobile/noyau/push/service_push.dart';
import 'package:flutter_test/flutter_test.dart';

NotificationRecue _notification(
  String classe,
  Map<String, dynamic> donnees, {
  String? lue,
  String cree = '2026-11-05T10:00:00',
}) => NotificationRecue.depuisJson({
  'id': '${donnees.hashCode}$classe',
  'type': 'App\\Notifications\\$classe',
  'data': donnees,
  'read_at': lue,
  'created_at': cree,
});

void main() {
  group('Notifications', () {
    test('lecture d une page et de la classe sans espace de noms', () {
      final page = PageNotifications.depuisJson({
        'notifications': [
          {
            'id': 'a1',
            'type': 'App\\Notifications\\TaskAssigned',
            'data': {},
            'read_at': null,
            'created_at': '2026-11-05T10:00:00',
            'category': 'principal',
          },
        ],
        'total_count': 1,
        'unread_count': 3,
      });
      expect(page.nonLues, 3);
      expect(page.notifications.single.classe, 'TaskAssigned');
      expect(page.notifications.single.categorie, CategorieNotification.principal);
    });

    test('message de discussion : titre avec l expéditeur et lien vers le projet', () {
      final f = formaterNotification(
        _notification('NewMessageNotification', {
          'sender_name': 'Paul NDONG',
          'context': 'IA & Robotique',
          'content_preview': 'rapport-final.pdf',
          'project_id': 12,
        }),
      );
      expect(f.titre, 'Paul NDONG dans « IA & Robotique »');
      expect(f.message, 'rapport-final.pdf');
      expect(f.lien, '/pipeline/12');
    });

    test('liens : rendez-vous, requête, adresse du site web, annonce, rien de plus précis', () {
      expect(
        formaterNotification(_notification('AppointmentConfirmed', {'appointment_id': 5})).lien,
        '/rendez-vous/5',
      );
      expect(
        formaterNotification(_notification('RequestUpdated', {'request_id': 8})).lien,
        '/requetes/8',
      );
      expect(
        formaterNotification(
          _notification('X', {'url': 'https://cnxlink.cnx4-0.com/user/announcements/3'}),
        ).lien,
        '/annonces/3',
      );
      expect(
        formaterNotification(_notification('X', {'url': 'https://exemple.org/page'})).lien,
        'https://exemple.org/page',
      );
      final annonce = formaterNotification(
        _notification('EventPublished', {'event_id': 4, 'event_title': 'Bienvenue'}),
      );
      expect(annonce.titre, 'Annonce · Bienvenue');
      expect(annonce.lien, '/annonces/4');
      expect(formaterNotification(_notification('Inconnue', {})).lien, isNull);
    });

    test('une affectation à un projet ouvre le projet depuis la notification push', () {
      expect(lienDuMessage({'type': 'ProjectAssigned', 'project_id': 42}), '/pipeline/42');
    });

    test('type affiché au-dessus du texte', () {
      expect(typeNotification(_notification('TaskAssigned', {})), TypeNotification.tache);
      expect(
        typeNotification(_notification('AppointmentConfirmed', {'appointment_id': 2})),
        TypeNotification.rendezVous,
      );
      expect(typeNotification(_notification('AccessRequestApproved', {})), TypeNotification.acces);
      expect(
        typeNotification(_notification('MemberAdded', {'project_id': 3})),
        TypeNotification.projet,
      );
      expect(typeNotification(_notification('Divers', {})), TypeNotification.autre);
    });

    test('tri : non lues d abord, puis les plus récentes', () {
      final triees = trierNotifications([
        _notification('A', {'n': 1}, lue: '2026-11-05T11:00:00'),
        _notification('B', {'n': 2}, cree: '2026-11-01T10:00:00'),
        _notification('C', {'n': 3}, cree: '2026-11-04T10:00:00'),
      ]);
      expect(triees.map((n) => n.classe), ['C', 'B', 'A']);
    });
    test(
      'périodes : aujourd hui, hier, cette semaine, plus ancien, du plus récent au plus ancien',
      () {
        final maintenant = DateTime(2026, 11, 18, 9);
        final groupes = grouperParPeriode([
          _notification('Ancienne', {'n': 1}, cree: '2026-11-02T10:00:00'),
          _notification('Hier', {'n': 2}, cree: '2026-11-17T22:00:00'),
          _notification('Matin', {'n': 3}, cree: '2026-11-18T08:00:00'),
          _notification('Semaine', {'n': 4}, cree: '2026-11-14T10:00:00'),
          _notification('Aube', {'n': 5}, cree: '2026-11-18T06:00:00'),
        ], maintenant: maintenant);
        expect(groupes.map((g) => g.$1), [
          PeriodeNotification.aujourdhui,
          PeriodeNotification.hier,
          PeriodeNotification.semaine,
          PeriodeNotification.plusAncien,
        ]);
        expect(groupes.first.$2.map((n) => n.classe), ['Matin', 'Aube']);
        expect(periodeNotification(null), PeriodeNotification.plusAncien);
      },
    );
  });
}
