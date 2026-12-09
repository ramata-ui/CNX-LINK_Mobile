import 'package:cnx_mobile/modules/pipeline/depot_pipeline.dart';
import 'package:cnx_mobile/modules/pipeline/modeles_pipeline.dart';
import 'package:cnx_mobile/modules/pipeline/regles_pipeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  AffairePipeline affaire(Map<String, dynamic> champs) =>
      AffairePipeline.depuisJson({'id': 1, 'name': 'Portail', ...champs});

  test('étape d\'une affaire selon son statut', () {
    expect(etapeDe(affaire({'status': 'opportunite'})), EtapePipeline.opportunite);
    expect(etapeDe(affaire({'status': 'evaluation'})), EtapePipeline.offre);
    expect(etapeDe(affaire({'status': 'realisation'})), EtapePipeline.projet);
    expect(etapeDe(affaire({'status': 'Rex'})), EtapePipeline.projet);
  });

  test('photo du projet : chemin « image » du stockage complété, image_url prioritaire', () {
    AffairePipeline affaire(Map<String, dynamic> champs) =>
        AffairePipeline.depuisJson({'id': 1, 'name': 'P', 'status': 'realisation', ...champs});
    expect(affaire({'image': 'projects/vue.jpg'}).photo, endsWith('/storage/projects/vue.jpg'));
    expect(
      affaire({'image': 'storage/projects/vue.jpg'}).photo,
      endsWith('/storage/projects/vue.jpg'),
    );
    expect(
      affaire({'image': 'projects/a.jpg', 'image_url': 'https://cdn.test/b.jpg'}).photo,
      'https://cdn.test/b.jpg',
    );
    expect(affaire({}).photo, isNull);
  });

  test('montant lisible en K et M FCFA', () {
    expect(montant(150000), '150 K FCFA');
    expect(montant('5800000'), '5,8 M FCFA');
    expect(montant(2000000), '2 M FCFA');
    expect(montant(null), '—');
  });

  test('membres mis en avant : filtrés seulement si le serveur le précise', () {
    final avecDrapeau = affaire({
      'users': [
        {
          'id': 1,
          'full_name': 'Awa Diallo',
          'pivot': {'is_featured': 1},
        },
        {
          'id': 2,
          'full_name': 'Marc Obame',
          'pivot': {'is_featured': 0},
        },
      ],
    });
    expect(membresMisEnAvant(avecDrapeau.membres).map((m) => m.nom), ['Awa Diallo']);
    final sansDrapeau = affaire({
      'users': [
        {'id': 1, 'full_name': 'Awa Diallo'},
        {'id': 2, 'first_name': 'Marc', 'last_name': 'Obame'},
      ],
    });
    expect(membresMisEnAvant(sansDrapeau.membres).map((m) => m.nom), ['Awa Diallo', 'Marc Obame']);
  });

  test('dates du cycle : date affichée prioritaire, sinon historique', () {
    final dates = datesDuCycle(
      affaire({
        'status': 'realisation',
        'created_at': '2026-01-05T10:00:00Z',
        'status_history': [
          {'status': 'initialisation', 'changed_at': '2026-03-01T10:00:00Z'},
          {'status': 'realisation', 'changed_at': '2026-05-01T10:00:00Z'},
        ],
        'pipeline_stage_dates': [
          {'stage': 'realisation', 'display_date': '2026-04-15'},
        ],
      }),
    );
    expect(dates['opportunite']!.month, 1);
    expect(dates['initialisation']!.month, 3);
    expect(dates['realisation']!.month, 4);
    expect(indexEtapeActuelle('realisation'), 3);
  });

  test('avancement : celui du serveur, sinon la part de sprints terminés', () {
    const sprints = [
      SprintProjet(id: 1, nom: 'S1', ordre: 1, statut: 'termine'),
      SprintProjet(id: 2, nom: 'S2', ordre: 2, statut: 'en_cours'),
    ];
    expect(avancement(affaire({'project_percentage': 45}), sprints), 45);
    expect(avancement(affaire({}), sprints), 50);
    expect(avancement(affaire({}), const []), isNull);
  });

  test('message : balises HTML retirées', () {
    final message = MessageProjet.depuisJson({
      'id': 3,
      'content': '<p>Bonjour &amp; merci</p><p>À demain</p>',
      'sender_id': 9,
      'sender': {'id': 9, 'full_name': 'Kevin'},
      'created_at': '2026-11-03T09:00:00Z',
    });
    expect(message.contenu, 'Bonjour & merci\nÀ demain');
    expect(message.nomAuteur, 'Kevin');
  });

  test('documents généraux : rubrique en texte JSON, chemins et épinglés', () {
    final projet = affaire({
      'chart': 'projets/charte.pdf',
      'documents':
          '[{"path":"projets/devis%20final.pdf","name":"Devis final.pdf","uploaded_at":"2026-10-02T10:00:00Z"}]',
      'chart_files': ['projets/charte.pdf'],
      'featured_documents': [
        {'id': 12, 'name': 'Compte-rendu.docx', 'url': 'docs/cr.docx', 'source_name': 'Phase 1'},
      ],
    });
    final documents = projet.documentsDeRubrique('documents', 'Documents');
    expect(documents.single.nom, 'Devis final.pdf');
    expect(
      adressesDocument(projet, documents.single).first,
      '/projects/1/download-document/devis%2520final.pdf',
    );

    final charte = projet.documentsDeRubrique('chart_files', 'Charte').single;
    expect(charte.nom, 'charte.pdf');
    expect(adressesDocument(projet, charte).first, '/projects/1/download-chart');

    final epingle = projet.documentsEpingles.single;
    expect(epingle.epingle, isTrue);
    expect(adressesDocument(projet, epingle).first, '/documents/12/download');
  });

  test("pièces jointes d'un message : route de téléchargement puis stockage", () {
    final message = MessageProjet.depuisJson({
      'id': 5,
      'content': '',
      'sender_id': 7,
      'created_at': '2026-11-03T09:00:00Z',
      'attachments': [
        {'id': 40, 'name': 'plan.pdf', 'url': 'messages/plan.pdf'},
        {'id': 41, 'name': 'note.docx', 'url': 'messages/note.docx', 'linked_from_drive': true},
      ],
    });
    expect(message.piecesJointes.length, 2);
    expect(message.piecesJointes.first.adresses.first, '/messages/5/attachments/40/download');
    expect(message.piecesJointes.first.adresses.last, endsWith('/storage/messages/plan.pdf'));
    expect(message.piecesJointes.last.adresses.first, '/documents/41/download');
  });
}
