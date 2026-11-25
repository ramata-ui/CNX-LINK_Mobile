import 'package:cnx_mobile/noyau/fichiers/classement_document.dart';
import 'package:cnx_mobile/noyau/fichiers/drive.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('document du module : nom propre, origine, source et id', () {
    final d = documentDepuisModule({
      'id': 42,
      'name': '1712345678_devis',
      'extension': 'PDF',
      'linkable_type': r'App\Models\Project',
      'project_name': 'Projet Alpha',
      'updated_at': '2026-11-09T10:00:00Z',
      'size_bytes': 2048,
      'storage_path': 'documents/abc.pdf',
    });
    expect(d.nom, 'devis.pdf');
    expect(d.source, SourceDrive.projet);
    expect(d.origine, 'Projet Alpha');
    expect(d.parReference, isTrue);
    expect(d.nomStocke, 'abc.pdf');
  });

  test("entrée de l'agrégat : sans adresse ignorée, demande reconnue", () {
    expect(documentDepuisAgregat({'title': 'x'}, 0), isNull);
    final d = documentDepuisAgregat({
      'url': 'requests/xyz.docx',
      'title': 'Note',
      'source_type': 'request',
      'ticket_number': 'REQ-7',
    }, 0)!;
    expect(d.nom, 'Note.docx');
    expect(d.source, SourceDrive.requete);
    expect(d.origine, 'Demande REQ-7');
    expect(d.parReference, isFalse);
  });

  test(
    'fusion : une pièce déjà dans GET /documents n’est pas reprise, la plus récente d’abord',
    () {
      final module = [
        documentDepuisModule({
          'id': 1,
          'name': 'a.pdf',
          'storage_path': 'documents/a.pdf',
          'updated_at': '2026-11-01T00:00:00Z',
        }),
      ];
      final agregat = [
        documentDepuisAgregat({'url': 'documents/a.pdf', 'date': '2026-11-01'}, 0)!,
        documentDepuisAgregat({
          'url': 'events/b.png',
          'date': '2026-11-05',
          'source_type': 'event',
        }, 1)!,
        documentDepuisAgregat({'url': 'events/c.png', 'document_id': 1}, 2)!,
      ];
      final tous = fusionnerDrive(module, agregat);
      expect(tous.map((d) => d.nomStocke), ['b.png', 'a.pdf']);
    },
  );

  test('document du Drive joint par son id, sans fichier ni classement', () async {
    final donnees = FormData();
    await FichierClasse.duDrive(
      documentDepuisModule({'id': 9, 'name': 'cahier.pdf'}),
    ).ajouterA(donnees, 'attachment');
    expect(donnees.fields.map((c) => '${c.key}=${c.value}'), ['attachment_document_id=9']);
    expect(donnees.files, isEmpty);
  });
}
