import 'package:cnx_mobile/modules/documents/depot_documents.dart';
import 'package:cnx_mobile/modules/documents/modeles_documents.dart';
import 'package:cnx_mobile/modules/documents/regles_documents.dart';
import 'package:cnx_mobile/noyau/api/resultat.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('le tableau de bord compte uniquement les espaces documentaires autorisés', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://exemple.test/api/v1'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final parent = options.queryParameters['parent'];
          final dossiers = parent == 'module:pipeline'
              ? [
                  {'key': 'project:42', 'label': 'Projet', 'count': 0},
                ]
              : [
                  {'key': 'module:support', 'label': 'Requêtes', 'count': 0},
                  {'key': 'module:announcements', 'label': 'Annonces', 'count': 13},
                ];
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: {
                'data': {'folders': dossiers},
              },
            ),
          );
        },
      ),
    );

    final resultat = await DepotDocuments(
      dio,
    ).nombreDocumentsAssocies(modules: {'module:support'}, avecPipeline: true);

    expect(resultat, isA<Succes<int>>());
    expect((resultat as Succes<int>).donnee, 0);
    dio.close();
  });

  group('Documents', () {
    test('le préfixe technique est retiré du nom', () {
      expect(nettoyerNomDocument('1730000000_contrat.pdf'), 'contrat.pdf');
      expect(nettoyerNomDocument('Rapport 2026.pdf'), 'Rapport 2026.pdf');
    });

    test('famille du document selon sa rubrique ou son nom', () {
      expect(
        familleDocument(const DocumentEspace(id: 1, nom: 'Charte projet.pdf')),
        FamilleDocuments.tactique,
      );
      expect(
        familleDocument(const DocumentEspace(id: 2, nom: 'x.pdf', codeType: 'contrat')),
        FamilleDocuments.strategique,
      );
      expect(
        familleDocument(const DocumentEspace(id: 3, nom: 'Compte rendu.docx')),
        FamilleDocuments.operationnel,
      );
    });

    test('regroupement par catégorie dans l ordre du catalogue, sans catégorie en dernier', () {
      final groupes = grouperParCategorie(
        const [
          DocumentEspace(id: 1, nom: 'a'),
          DocumentEspace(id: 2, nom: 'b', idCategorie: 7),
          DocumentEspace(id: 3, nom: 'c', idCategorie: 5),
          DocumentEspace(id: 4, nom: 'd', idCategorie: 9, libelleCategorie: 'Hors catalogue'),
        ],
        const [
          CategorieDocument(id: 5, libelle: 'Juridique'),
          CategorieDocument(id: 7, libelle: 'Technique'),
        ],
      );
      expect(groupes.map((g) => g.libelle), [
        'Juridique',
        'Technique',
        'Hors catalogue',
        'Sans catégorie',
      ]);
    });

    test('tri : ordre choisi, puis du plus récent au plus ancien', () {
      final documents = [
        DocumentEspace(id: 1, nom: 'ancien', envoyeLe: DateTime(2026)),
        DocumentEspace(id: 2, nom: 'recent', envoyeLe: DateTime(2026, 6)),
        const DocumentEspace(id: 3, nom: 'premier', ordre: 1),
      ]..sort(comparerDocuments);
      expect(documents.map((d) => d.id), [3, 2, 1]);
    });
  });
}
