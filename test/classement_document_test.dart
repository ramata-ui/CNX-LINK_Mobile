import 'package:cnx_mobile/noyau/fichiers/classement_document.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ElementClassement element(Map<String, dynamic> json) => ElementClassement.depuisJson(json);

  test('catégorie proposée pour le support, par code ou libellé', () {
    final categories = [
      element({'id': 1, 'code': 'strategic', 'label': 'Stratégique'}),
      element({'id': 2, 'code': 'demandes_de_support', 'label': 'Demandes de support'}),
    ];
    expect(categorieSuggeree('support', categories)?.id, 2);
    expect(
      categorieSuggeree('support', [
        element({'id': 3, 'code': 'x', 'label': 'Requêtes'}),
      ])?.id,
      3,
    );
    expect(categorieSuggeree('support', [categories.first]), isNull);
  });

  test('types et sous-catégories de la catégorie, dans leur ordre', () {
    final taxonomie = TaxonomieDocuments(
      categories: [
        element({'id': 2, 'code': 'support', 'label': 'Support'}),
      ],
      sousCategories: [
        element({'id': 8, 'category_id': 2, 'label': 'B', 'display_order': 2}),
        element({'id': 7, 'category_id': 2, 'label': 'A', 'display_order': 1}),
        element({'id': 9, 'category_id': 3, 'label': 'Autre'}),
      ],
      types: [
        element({'id': 20, 'category_id': 2, 'code': 'capture', 'label': "Capture d'écran"}),
        element({'id': 21, 'category_id': 3, 'code': 'offre', 'label': 'Offre'}),
      ],
    );
    expect(taxonomie.sousCategoriesDe(2).map((s) => s.id), [7, 8]);
    expect(taxonomie.typesDe(2).map((t) => t.code), ['capture']);
    expect(taxonomie.typesDe(null), isEmpty);
  });

  test('champs envoyés avec la pièce jointe', () {
    const classement = ClassementDocument(idCategorie: 2, codeType: 'capture');
    expect(classement.champs('attachment'), {
      'attachment_category_id': '2',
      'attachment_document_type': 'capture',
    });
  });
}
