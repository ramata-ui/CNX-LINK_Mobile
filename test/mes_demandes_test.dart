import 'package:cnx_mobile/modules/mes_demandes/modeles_mes_demandes.dart';
import 'package:cnx_mobile/modules/mes_demandes/regles_mes_demandes.dart';
import 'package:cnx_mobile/modules/pipeline/modeles_pipeline.dart';
import 'package:cnx_mobile/modules/pipeline/regles_pipeline.dart';
import 'package:cnx_mobile/modules/support/modeles_support.dart';
import 'package:cnx_mobile/modules/support/regles_support.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final domaine = DomaineCapacite.depuisJson({
    'id': 3,
    'code': 'EXO_GO',
    'name': 'Exo Go',
    'subtitle': 'Externalisation',
    'description': 'Courte',
    'long_description': 'Longue description',
    'icon': 'Rocket',
    'accent_color': '#1a73e8',
    'referent': {'full_name': 'Awa Ndong'},
    'platform_ids': [1, '2'],
    'offers': [
      {'id': 10, 'label': 'Audit', 'description': null, 'status': 'actif'},
      {'id': 11, 'label': 'Pilotage', 'status': 'inactif'},
    ],
    'projects_count': 0,
    'requests_count': 2,
    'display_order': 1,
  });

  test('domaine lu comme le site web', () {
    expect(domaine.description, 'Longue description');
    expect(domaine.idsPlateformes, [1, 2]);
    expect(domaine.offres.map((o) => o.disponible), [true, false]);
    expect(domaine.estEngage, isFalse);
    expect(domaine.nomReferent, 'Awa Ndong');
    expect(couleurDomaine(domaine.couleur).toARGB32(), 0xFF1A73E8);
    expect(couleurDomaine('bleu').toARGB32(), 0xFF099955);
  });

  test('accroche et abréviation : saisie, sinon initiales des mots significatifs', () {
    expect(
      ajouterAbreviation('Socle technique et infrastructure', ''),
      'Socle technique et infrastructure (STI)',
    );
    expect(ajouterAbreviation('Paie', ''), 'Paie');
    expect(ajouterAbreviation('Gestion des talents', 'GDT'), 'Gestion des talents (GDT)');
  });

  test('répartition des affaires du domaine par étape', () {
    AffairePipeline affaire(int id, String statut, String code) => AffairePipeline.depuisJson({
      'id': id,
      'name': 'A$id',
      'status': statut,
      'project_types': [
        {'code': code, 'label': code},
      ],
    });
    final affaires = [
      affaire(1, 'opportunite', 'EXO_GO'),
      affaire(2, 'evaluation', 'EXO_GO'),
      affaire(3, 'realisation', 'EXO_GO'),
      affaire(4, 'realisation', 'DATA_GO'),
    ];
    expect(repartitionDomaine(domaine, affaires), {
      EtapePipeline.opportunite: 1,
      EtapePipeline.offre: 1,
      EtapePipeline.projet: 1,
    });
  });

  test("statut d'une plateforme : CNX ONE selon son accès, les autres selon l'accès réel", () {
    final cnxOne = PlateformeCnx.depuisJson({
      'id': 1,
      'name': 'CNX ONE',
      'has_real_access_check': true,
    });
    final autre = PlateformeCnx.depuisJson({'id': 2, 'name': 'CNX INFRA'});
    expect(
      statutPlateforme(cnxOne, acces: const {}, cnxOneActif: false),
      StatutPlateforme.nonActive,
    );
    expect(statutPlateforme(cnxOne, acces: const {}, cnxOneActif: true), StatutPlateforme.actif);
    expect(
      statutPlateforme(autre, acces: const {2: true}, cnxOneActif: false),
      StatutPlateforme.actif,
    );
    expect(
      statutPlateforme(autre, acces: const {}, cnxOneActif: false),
      StatutPlateforme.surDemande,
    );
  });

  test('demande pré-remplie : type imposé par la cible, sinon par le libellé', () {
    final categories = [
      CategorieSupport.depuisJson({
        'id': 1,
        'code': 'domaines',
        'label': 'Domaines',
        'source': 'capability_domain',
        'types': [
          {'id': 5, 'code': 'exo-go', 'label': 'Exo Go', 'capability_domain_id': 3},
        ],
      }),
      CategorieSupport.depuisJson({
        'id': 2,
        'code': 'classique',
        'label': 'Classique',
        'source': 'custom',
        'types': [
          {'id': 6, 'code': 'technique', 'label': 'Technique'},
        ],
      }),
    ];
    final offre = demandeOffre(domaine, domaine.offres.first);
    expect(offre.idOffre, 10);
    expect(typeDeLaCible(categories, offre.cible)?.type.id, 5);
    expect(typeDeLibelle(categories, demandeEngagement(domaine).type)?.type.id, 6);
    expect(typeDeLaCible(categories, null), isNull);
  });

  test('offres en cours, résumé des cartes et accords', () {
    final requete = RequeteSupport.depuisJson({'id': 1, 'capability_domain_offer_id': 11});
    final catalogue = CatalogueCapacites(
      domaines: [domaine],
      plateformes: const [],
      idsOffresEnCours: const {10},
    );
    expect(offresEnCours(domaine, const {}, const []), isEmpty);
    expect(offresEnCours(domaine, const {10}, [requete]).map((o) => o.id), [10, 11]);
    expect(nombreOffresEnCours(catalogue, const []), 1);
    expect(resumeDomaine(domaine), '1 offre disponible');
    expect(pluriel(2, 'domaine'), '2 domaines');
    expect(pluriel(0, 'plateforme'), '0 plateforme');
  });

  test('demande rapide : type de la cible, priorité retrouvée, formulaire pour un projet', () {
    final categories = [
      CategorieSupport.depuisJson({
        'id': 2,
        'code': 'classique',
        'label': 'Classique',
        'source': 'custom',
        'types': [
          {'id': 6, 'code': 'technique', 'label': 'Technique'},
        ],
      }),
    ];
    final priorites = [
      const PrioriteRequete(code: 'low', libelle: 'Basse'),
      const PrioriteRequete(code: 'medium', libelle: 'Moyenne'),
    ];
    expect(typeDemandeRapide(categories, demandeEngagement(domaine))?.id, 6);
    expect(typeDemandeRapide(const [], demandeEngagement(domaine)), isNull);
    expect(prioriteParDefaut(priorites, 'Moyenne'), 'medium');
    expect(prioriteParDefaut(priorites, 'inconnue'), 'low');
  });

  test('accès CNX ONE et entreprises lus sur /users/me', () {
    final etat = EtatCnxOne.depuisJson({
      'status': 'success',
      'data': {
        'cnxone_access_enabled': true,
        'enterprise': {'id': 1, 'name': 'Alpha'},
        'secondary_enterprises': [
          {'id': 2, 'name': 'Beta'},
          {'id': 1, 'name': 'Alpha'},
        ],
      },
    });
    expect(etat.actif, isTrue);
    expect(etat.entreprises.map((e) => e.nom), ['Alpha', 'Beta']);
  });
}
