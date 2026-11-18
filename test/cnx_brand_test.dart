import 'package:cnx_mobile/modules/cnx_brand/depot_cnx_brand.dart';
import 'package:cnx_mobile/modules/cnx_brand/modeles_cnx_brand.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('document : catégorie, auteur, mise en avant et nom du fichier complété', () {
    final d = DocumentBrand.depuisJson({
      'id': 3,
      'name': 'Flyer CNX LINK 2026',
      'description': 'Version A5',
      'category': {'id': 1, 'name': 'Flyers'},
      'extension': 'PDF',
      'mime_type': 'application/pdf',
      'size_bytes': 1572864,
      'storage_path': 'cnx-brand/flyer.pdf',
      'uploader': {'id': 9, 'full_name': 'Équipe CNX'},
      'is_featured': 1,
    });
    expect(d.categorie?.nom, 'Flyers');
    expect(d.auteur, 'Équipe CNX');
    expect(d.enAvant, isTrue);
    expect(d.estPdf, isTrue);
    expect(d.nomFichier, 'Flyer CNX LINK 2026.pdf');
    expect(d.adresse, endsWith('cnx-brand/flyer.pdf'));
    expect(tailleBrand(d.taille), '1,5 Mo');
  });

  test(
    'vignette : la miniature prime, une image se montre elle-même, un PDF sans miniature non',
    () {
      final image = DocumentBrand.depuisJson({
        'id': 1,
        'name': 'Logo',
        'mime_type': 'image/png',
        'url': 'https://exemple.test/logo.png',
      });
      expect(image.nature, NatureBrand.image);
      expect(image.vignette, 'https://exemple.test/logo.png');

      final video = DocumentBrand.depuisJson({
        'id': 2,
        'name': 'Clip',
        'mime_type': 'video/mp4',
        'url': 'https://utfs.io/f/abc',
        'thumbnail_url': 'https://exemple.test/clip.jpg',
      });
      expect(video.nature, NatureBrand.video);
      expect(video.vignette, 'https://exemple.test/clip.jpg');

      final pdf = DocumentBrand.depuisJson({
        'id': 4,
        'name': 'Brochure.pdf',
        'extension': 'pdf',
        'mime_type': 'application/pdf',
      });
      expect(pdf.vignette, isNull);
      expect(pdf.nomFichier, 'Brochure.pdf');
    },
  );

  test('page : paginateur brut ou enveloppé dans data', () {
    final brut = pageDepuisJson({
      'data': [
        {'id': 1, 'name': 'A'},
        {'id': 2, 'name': 'B'},
      ],
      'last_page': 3,
      'total': 25,
    });
    expect(brut.documents.map((d) => d.nom), ['A', 'B']);
    expect(brut.derniere, 3);
    expect(brut.total, 25);

    final enveloppe = pageDepuisJson({
      'data': {
        'data': [
          {'id': 5, 'name': 'C'},
        ],
        'last_page': 1,
        'total': 1,
      },
    });
    expect(enveloppe.documents.single.id, 5);
    expect(pageDepuisJson(null).documents, isEmpty);
  });
}
