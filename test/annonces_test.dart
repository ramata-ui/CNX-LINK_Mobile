import 'package:cnx_mobile/modules/annonces/depot_annonces.dart';
import 'package:cnx_mobile/modules/annonces/modeles_annonces.dart';
import 'package:cnx_mobile/modules/annonces/regles_annonces.dart';
import 'package:cnx_mobile/noyau/api/resultat.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('annonces : récupère aussi la page contenant une annonce mise en avant', () async {
    final pagesDemandees = <int>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://exemple.test/api/v1'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final page = options.queryParameters['page'] as int;
          pagesDemandees.add(page);
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: {
                'data': [
                  {
                    'id': page,
                    'title': 'Annonce $page',
                    'status': 'Publié',
                    if (page == 2) 'is_featured': true,
                  },
                ],
                'current_page': page,
                'last_page': 2,
              },
            ),
          );
        },
      ),
    );

    final resultat = await DepotAnnonces(dio).annonces();

    expect(pagesDemandees, [1, 2]);
    switch (resultat) {
      case Succes(:final donnee):
        expect(donnee.map((annonce) => annonce.miseEnAvant), [false, true]);
      case Echec(:final erreur):
        fail(erreur.message);
    }
    dio.close();
  });

  group('Annonces', () {
    test('lecture : type, publication et pièces jointes sous les deux formes', () {
      final annonce = Annonce.depuisJson({
        'id': 4,
        'title': 'Bienvenue',
        'content': '<p>Bonjour</p>',
        'status': 'Publié',
        'media_path': 'events/video.mp4',
        'media_type': 'video/mp4',
        'documents': [
          'documents/1730000000_guide.pdf',
          {'id': 9, 'name': 'Programme.pdf', 'path': 'documents/programme.pdf'},
        ],
      });
      expect(annonce.type, TypeAnnonce.video);
      expect(annonce.estPubliee, isTrue);
      expect(annonce.piecesJointes.map((p) => p.nom), ['guide.pdf', 'Programme.pdf']);
      expect(annonce.piecesJointes.last.adresses.first, '/documents/9/download');
      expect(Annonce.depuisJson({'id': 5, 'status': 'Brouillon'}).type, TypeAnnonce.texte);
      expect(Annonce.depuisJson({'id': 6, 'featured': '1'}).miseEnAvant, isTrue);
      expect(Annonce.depuisJson({'id': 7, 'media_path': 'events/clip.mp4'}).estVideo, isTrue);
    });

    test('réactions : anciens émojis comptés dans le bon camp, ma réaction repérée', () {
      final resume = resumerReactions(const [
        Reaction(idUtilisateur: 1, emoji: '👍'),
        Reaction(idUtilisateur: 2, emoji: '❤️'),
        Reaction(idUtilisateur: 3, emoji: '😡'),
      ], 3);
      expect(resume.compteurs[SensReaction.aime], 2);
      expect(resume.compteurs[SensReaction.aimePas], 1);
      expect(resume.monSens, SensReaction.aimePas);
    });

    test('commentaires : arbre des réponses et mentions', () {
      final arbre = construireArbre([
        CommentaireAnnonce(
          id: 2,
          idUtilisateur: 1,
          idParent: 1,
          contenu: 'réponse',
          creeLe: DateTime(2026, 11, 2),
        ),
        CommentaireAnnonce(id: 1, idUtilisateur: 1, contenu: 'premier', creeLe: DateTime(2026, 11)),
        const CommentaireAnnonce(id: 3, idUtilisateur: 2, idParent: 99, contenu: 'orpheline'),
      ]);
      expect(arbre.map((n) => n.commentaire.id), [3, 1]);
      expect(arbre.last.reponses.single.commentaire.id, 2);
      final segments = analyserContenu('Merci @[Awa Diallo](7) !');
      expect(segments.map((s) => s.texte), ['Merci ', '@Awa Diallo', ' !']);
      expect(segments[1].mention, isTrue);
    });

    test('période : bornes incluses, sans date exclue', () {
      final periode = DateTimeRange(start: DateTime(2026, 11), end: DateTime(2026, 11, 30));
      expect(
        estDansPeriode(Annonce.depuisJson({'id': 1, 'created_at': '2026-11-30T22:00:00'}), periode),
        isTrue,
      );
      expect(
        estDansPeriode(Annonce.depuisJson({'id': 2, 'created_at': '2026-10-31T10:00:00'}), periode),
        isFalse,
      );
      expect(estDansPeriode(Annonce.depuisJson({'id': 3}), periode), isFalse);
    });
  });
}
