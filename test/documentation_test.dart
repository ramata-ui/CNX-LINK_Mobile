import 'package:cnx_mobile/modules/documentation/contenu_documentation.dart';
import 'package:cnx_mobile/modules/documentation/regles_documentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Mêmes cas que fonctionnalites/documentation/utilitaires/documentation.test.ts du site.
const _module = ModuleDocumentation(
  id: 'support',
  libelle: 'Requêtes',
  icone: Icons.chat_bubble_outline_rounded,
  categorie: 'Pilotage',
  ordre: 0,
  description: 'Vos échanges.',
  articles: [
    ArticleDocumentation(
      id: 'suivre',
      titre: 'Suivre ses requêtes',
      resume: 'Les onglets et les vues.',
      etapes: [
        EtapeDocumentation(titre: 'Les onglets', texte: 'Quatre onglets.'),
        EtapeDocumentation(
          titre: 'Vue Kanban',
          texte: 'Une colonne par statut.',
          privilege: 'client.support.submitted',
        ),
      ],
    ),
    ArticleDocumentation(
      id: 'creer',
      titre: 'Créer une requête',
      resume: 'Le formulaire.',
      etapes: [
        EtapeDocumentation(
          titre: 'Ouvrir le formulaire',
          texte: 'Le bouton vert.',
          privilege: 'client.support.create',
        ),
      ],
    ),
  ],
);

void main() {
  test('droits : points sans le privilège retirés, article vide retiré', () {
    final [module] = filtrerParDroits([_module], (_) => false);
    expect(module.articles.map((a) => a.id), ['suivre']);
    expect(module.articles.single.etapes.map((e) => e.titre), ['Les onglets']);
    expect(filtrerParDroits([_module], (_) => true).single.articles, hasLength(2));
  });

  test('droits : point gardé par une permission absente masqué', () {
    const equipe = ModuleDocumentation(
      id: 'equipe',
      libelle: 'Mon équipe',
      icone: Icons.group_outlined,
      categorie: 'Compte',
      ordre: 0,
      description: 'Les membres.',
      articles: [
        ArticleDocumentation(
          id: 'membres',
          titre: 'Mon équipe',
          resume: 'Les membres.',
          etapes: [
            EtapeDocumentation(
              titre: 'Les membres',
              texte: 'Leur rôle.',
              permission: 'client.members.manage',
            ),
          ],
        ),
      ],
    );
    expect(filtrerParDroits([equipe], (_) => true, (_) => false), isEmpty);
  });

  test('recherche : sans accents ni majuscules, jusque dans les points', () {
    expect(correspondARecherche(_module, 'REQUETES'), isTrue);
    expect(correspondARecherche(_module, 'kanban'), isTrue);
    expect(correspondARecherche(_module, 'agenda'), isFalse);
    expect(correspondARecherche(_module, '  '), isTrue);
  });

  test('catégories : ordre du menu, puis ordre propre', () {
    final categories = regrouperParCategorie(modulesDocumentation);
    expect(categories.map((c) => c.categorie), ['Pilotage', 'Compte']);
    expect(categories.first.modules.first.id, 'dashboard');
  });

  test('libellés de l’interface repérés entre guillemets', () {
    expect(decouperLibelles('Cliquez sur « Soumettre » puis « Annuler ».'), [
      'Cliquez sur ',
      'Soumettre',
      ' puis ',
      'Annuler',
      '.',
    ]);
    expect(decouperLibelles('Sans libellé.'), ['Sans libellé.']);
  });

  test('contenu du site repris en entier, une minute de lecture au moins', () {
    expect(modulesDocumentation, hasLength(11));
    expect(modulesDocumentation.expand((m) => m.articles), hasLength(22));
    expect(estimerMinutesLecture(_module), 1);
  });
}
