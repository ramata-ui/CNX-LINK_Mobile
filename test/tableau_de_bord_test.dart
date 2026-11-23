import 'package:cnx_mobile/modules/accueil/calculs_tableau_de_bord.dart';
import 'package:cnx_mobile/modules/accueil/modeles_tableau_de_bord.dart';
import 'package:cnx_mobile/modules/annonces/modeles_annonces.dart';
import 'package:cnx_mobile/noyau/session/privileges.dart';
import 'package:cnx_mobile/noyau/session/utilisateur.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Requete _requete({
  int id = 1,
  String statut = 'pending',
  int? createur,
  List<int>? destinataires,
  String? source,
}) => Requete(
  id: id,
  sujet: 'Sujet',
  statut: statut,
  idCreateur: createur,
  idsDestinataires: destinataires,
  source: source,
);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  const moi = 7;

  group('Requêtes reçues en attente', () {
    test('compte une requête en attente qui m\'est adressée', () {
      expect(
        estEnAttentePourClient(
          _requete(createur: 3, destinataires: [moi]),
          moi,
          estMembreEntreprise: true,
        ),
        isTrue,
      );
    });

    test('ignore mes propres requêtes, celles de CNX ONE et celles déjà traitées', () {
      expect(
        estEnAttentePourClient(
          _requete(createur: moi, destinataires: [moi]),
          moi,
          estMembreEntreprise: true,
        ),
        isFalse,
      );
      expect(
        estEnAttentePourClient(
          _requete(createur: 3, destinataires: [moi], source: 'cnxone'),
          moi,
          estMembreEntreprise: true,
        ),
        isFalse,
      );
      expect(
        estEnAttentePourClient(
          _requete(createur: 3, destinataires: [moi], statut: 'approved'),
          moi,
          estMembreEntreprise: true,
        ),
        isFalse,
      );
    });

    test('sans liste de destinataires : oui hors entreprise, non dans une entreprise', () {
      expect(
        estEnAttentePourClient(_requete(createur: 3), moi, estMembreEntreprise: false),
        isTrue,
      );
      expect(
        estEnAttentePourClient(_requete(createur: 3), moi, estMembreEntreprise: true),
        isFalse,
      );
    });
  });

  test('anneau des requêtes : mes requêtes seulement, quatre statuts toujours présents', () {
    final tranches = repartirRequetes([
      _requete(createur: moi, statut: 'approved'),
      _requete(createur: moi, statut: 'Approuvé'),
      _requete(createur: moi, statut: 'treated'),
      _requete(createur: 3),
    ], moi);
    final parLibelle = {for (final t in tranches) t.libelle: t.valeur};
    expect(parLibelle, {'En attente': 0, 'Approuvé': 2, 'Rejetée': 0, 'Annulée': 0, 'Traité': 1});
  });

  test('projets en cours : initialisation et réalisation, hors opportunités', () {
    expect(estProjetEnCours(const Projet(id: 1, nom: 'A', statut: 'realisation')), isTrue);
    expect(estProjetEnCours(const Projet(id: 2, nom: 'B', statut: 'cloture')), isFalse);
    expect(
      estProjetEnCours(
        const Projet(id: 3, nom: 'C', statut: 'initialisation', type: 'opportunite'),
      ),
      isFalse,
    );
    expect(etapeSuivante(const Projet(id: 1, nom: 'A', statut: 'realisation')), 'Clôturé');
  });

  test('projet visible : brouillon seulement pour son créateur', () {
    const brouillon = Projet(
      id: 1,
      nom: 'A',
      statut: 'realisation',
      statutPublication: 'brouillon',
      idsMembres: [moi],
    );
    expect(estVisibleDuClient(brouillon, moi), isFalse);
    expect(
      estVisibleDuClient(
        const Projet(id: 1, nom: 'A', statut: 'realisation', idsMembres: [moi]),
        moi,
      ),
      isTrue,
    );
  });

  test('sprints : pourcentage terminé et résumé', () {
    const sprints = [
      Sprint(id: 1, nom: 'Sprint 1', statut: 'termine'),
      Sprint(id: 2, nom: 'Sprint 2', statut: 'en_cours'),
      Sprint(id: 3, nom: 'Sprint 3', statut: 'a_venir'),
      Sprint(id: 4, nom: 'Sprint 4', statut: 'a_venir'),
    ];
    expect(pourcentageSprints(sprints), 25);
    expect(resumeSprints(sprints), 'Sprint 2 en cours');
    expect(pourcentageSprints(const []), isNull);
  });

  test('documents : doublons retirés et types par extension', () {
    const geres = [DocumentResume(titre: 'contrat.pdf', url: 'https://x/storage/contrat.pdf')];
    const herites = [
      DocumentResume(titre: 'Contrat', url: 'https://x/storage/contrat.pdf'),
      DocumentResume(titre: 'Photo', url: 'https://x/storage/photo.JPG'),
    ];
    final uniques = heritesSansDoublons(herites, geres);
    expect(uniques.length, 1);
    final tranches = repartirDocuments([...uniques, ...geres]);
    expect({for (final t in tranches) t.libelle: t.valeur}, {'Images': 1, 'PDF': 1});
  });

  test('courbe : 7 points, éléments comptés le bon jour', () {
    final maintenant = DateTime(2026, 11, 3, 15);
    final points = courbeActivite(
      [DateTime(2026, 11, 3, 9), DateTime(2026, 11, 3, 10), DateTime(2026, 11), DateTime(2026, 10)],
      jours: 7,
      maintenant: maintenant,
    );
    expect(points.length, 7);
    expect(points.last.valeur, 2);
    expect(points[points.length - 3].valeur, 1);
    expect(points.fold<int>(0, (s, p) => s + p.valeur), 3);
  });

  test('annonces du mois : publiées depuis le 1er', () {
    final maintenant = DateTime(2026, 11, 3);
    expect(
      annoncesDuMois([
        Annonce(id: 1, titre: 'A', contenu: '', statut: 'Publié', creeLe: DateTime(2026, 11, 2)),
        Annonce(id: 2, titre: 'B', contenu: '', statut: 'Brouillon', creeLe: DateTime(2026, 11, 2)),
        Annonce(id: 3, titre: 'C', contenu: '', statut: 'Publié', creeLe: DateTime(2026, 10, 30)),
      ], maintenant),
      1,
    );
  });

  test('annonces en avant : les annonces vidéo publiées passent en premier', () {
    final liste = annoncesMisesEnAvant([
      const Annonce(
        id: 1,
        titre: 'Image mise en avant',
        contenu: '',
        statut: 'Publié',
        miseEnAvant: true,
        cheminMedia: 'annonces/image.jpg',
      ),
      const Annonce(
        id: 2,
        titre: 'Autre vidéo mise en avant',
        contenu: '',
        statut: 'Publié',
        miseEnAvant: true,
        cheminMedia: 'annonces/video.mp4',
        typeMedia: 'video/mp4',
      ),
      const Annonce(
        id: 4,
        titre: 'Bienvenue',
        contenu: '',
        statut: 'Publié',
        miseEnAvant: true,
        cheminMedia: 'annonces/bienvenue.mp4',
        typeMedia: 'video/mp4',
      ),
      const Annonce(
        id: 3,
        titre: 'Vidéo brouillon',
        contenu: '',
        statut: 'Brouillon',
        miseEnAvant: true,
        typeMedia: 'video/mp4',
      ),
    ]);

    expect(liste.map((annonce) => annonce.id), [4, 2, 1]);
  });

  test('documents hérités visibles selon le niveau des documents de projet', () {
    const herites = [
      DocumentResume(titre: 'Contrat signé.pdf', typeSource: 'project', typeDocument: 'contracts'),
      DocumentResume(titre: 'Charte projet.pdf', typeSource: 'project'),
      DocumentResume(titre: 'Compte rendu.docx', typeSource: 'project'),
      DocumentResume(titre: 'Capture.png', typeSource: 'request'),
    ];
    expect(niveauDocumentProjet(herites[0]), NiveauDocumentProjet.strategique);
    expect(niveauDocumentProjet(herites[1]), NiveauDocumentProjet.tactique);
    expect(niveauDocumentProjet(herites[3]), isNull);
    // Un copil ne voit pas les documents stratégiques ; un rôle d'entreprise voit tout.
    expect(documentsVisibles(herites, 'copil').length, 3);
    expect(documentsVisibles(herites, 'client-collaborateur').length, 4);
    // Statut inconnu : seuls les documents hors projet restent.
    expect(documentsVisibles(herites, null).length, 1);
  });

  group('Droits', () {
    test('membre d\'entreprise avec droits détaillés : privilège et parents exigés', () {
      final manager = Utilisateur.depuisJson({
        'id': moi,
        'enterprise_role': {'name': 'Manager', 'enterprise_id': 4},
        'permissions': ['client.pipeline', 'client.pipeline.phases', 'client.support'],
      });
      expect(manager.peut('client.support'), isTrue);
      expect(manager.peut('client.documents'), isFalse);
      expect(manager.peut('client.pipeline.phases.details'), isFalse);
    });

    test('compte hors entreprise, ancien modèle : tout est ouvert', () {
      final client = Utilisateur.depuisJson({'id': moi, 'status': 'client', 'permissions': []});
      expect(client.peut('client.support'), isTrue);
      expect(client.peut('client.pipeline.phases.details'), isTrue);
    });
  });
}
