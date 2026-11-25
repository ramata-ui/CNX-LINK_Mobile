import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/resultat.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../annonces/depot_annonces.dart';
import '../annonces/modeles_annonces.dart';
import '../documents/depot_documents.dart';
import '../documents/regles_documents.dart';
import 'calculs_tableau_de_bord.dart';
import 'depot_tableau_de_bord.dart';
import 'modeles_tableau_de_bord.dart';

// Carte de statistique en haut du tableau de bord.
class CarteStatistique {
  const CarteStatistique({
    required this.libelle,
    required this.valeur,
    required this.couleur,
    required this.module,
    required this.chemin,
  });

  final String libelle;
  final int valeur;
  final Color couleur;

  // support, documents, annonces ou projets : choisit l'icône.
  final String module;
  final String chemin;
}

// Tout ce qu'affiche le tableau de bord. Un bloc vaut null quand le compte
// n'a pas le droit du module correspondant.
class DonneesTableauDeBord {
  const DonneesTableauDeBord({
    required this.utilisateur,
    required this.cartes,
    required this.projetsEnCours,
    required this.voitSprints,
    required this.datesActivite,
    required this.activites,
    required this.annoncesEnAvant,
    required this.anneauRequetes,
    required this.anneauDocuments,
    required this.requetesRecentes,
  });

  final Utilisateur utilisateur;
  final List<CarteStatistique> cartes;
  final List<Projet>? projetsEnCours;
  final bool voitSprints;
  final List<DateTime?> datesActivite;
  final List<Activite> activites;
  final List<Annonce> annoncesEnAvant;
  final List<Tranche>? anneauRequetes;
  final List<Tranche>? anneauDocuments;
  final List<Requete>? requetesRecentes;
}

// Charge les sources des modules autorisés en parallèle. Une source en échec
// compte comme vide ; si toutes échouent, l'écran affiche l'erreur.
final tableauDeBordProvider = FutureProvider<DonneesTableauDeBord>((ref) async {
  final utilisateur = await ref.watch(utilisateurConnecteProvider.future);
  if (utilisateur == null) throw const NonAutoriseException();

  final depot = ref.read(depotTableauDeBordProvider);
  final peutSupport = utilisateur.peut('client.support');
  final peutDocuments = utilisateur.peut('client.documents');
  final droitsDocuments = DroitsDocuments.de(utilisateur);
  final peutEspacesDocuments = peutDocuments && droitsDocuments.voir;
  final peutAnnonces = utilisateur.peut('client.announcements');
  final peutPipeline = utilisateur.peut('client.pipeline');

  final erreurs = <ExceptionCnx>[];
  Future<List<T>> charger<T>(bool autorise, Future<Resultat<List<T>>> Function() appel) async {
    if (!autorise) return <T>[];
    switch (await appel()) {
      case Succes(:final donnee):
        return donnee;
      case Echec(:final erreur):
        erreurs.add(erreur);
        return <T>[];
    }
  }

  Future<int> compterDocumentsAssocies() async {
    if (!peutEspacesDocuments) return 0;
    switch (await ref
        .read(depotDocumentsProvider)
        .nombreDocumentsAssocies(
          modules: droitsDocuments.modules.map((module) => module.cle).toSet(),
          avecPipeline: droitsDocuments.etapes.isNotEmpty,
        )) {
      case Succes(:final donnee):
        return donnee;
      case Echec(:final erreur):
        throw erreur;
    }
  }

  final (projets, requetes, annonces, geres, herites, nombreDocuments) = await (
    charger(peutPipeline, depot.projets),
    charger(peutSupport, depot.requetes),
    charger(peutAnnonces, ref.read(depotAnnoncesProvider).annonces),
    charger(peutEspacesDocuments, depot.documentsGeres),
    charger(peutEspacesDocuments, depot.documentsHerites),
    compterDocumentsAssocies(),
  ).wait;

  final nombreSources = [
    peutPipeline,
    peutSupport,
    peutAnnonces,
    peutEspacesDocuments,
    peutEspacesDocuments,
    peutEspacesDocuments,
  ].where((p) => p).length;
  if (nombreSources > 0 && erreurs.length == nombreSources) throw erreurs.first;

  final id = utilisateur.id;
  final mesProjets = projets.where((p) => estVisibleDuClient(p, id)).toList();
  // Comme le site web : documents hérités visibles selon leur niveau, sans ceux déjà dans le module Documents.
  final heritesUniques = heritesSansDoublons(documentsVisibles(herites, utilisateur.statut), geres);
  // Les anciennes routes /documents et /user-media peuvent renvoyer des fichiers
  // hors des espaces affectés au compte ; ne les affiche que si leur total concorde.
  final sourcesDocumentsConcordent = heritesUniques.length + geres.length == nombreDocuments;
  final heritesPourTableau = sourcesDocumentsConcordent ? heritesUniques : <DocumentResume>[];
  final documentsPourTableau = sourcesDocumentsConcordent
      ? [...heritesUniques, ...geres]
      : <DocumentResume>[];
  final maintenant = DateTime.now();

  return DonneesTableauDeBord(
    utilisateur: utilisateur,
    cartes: [
      if (peutSupport)
        CarteStatistique(
          libelle: 'Requêtes reçues en attente',
          valeur: requetes
              .where(
                (r) => estEnAttentePourClient(
                  r,
                  id,
                  estMembreEntreprise: utilisateur.estMembreEntreprise,
                ),
              )
              .length,
          couleur: const Color(0xFFB4531F),
          module: 'support',
          chemin: Routes.versRequetes(onglet: 'attente'),
        ),
      if (peutDocuments)
        CarteStatistique(
          libelle: 'Documents',
          valeur: nombreDocuments,
          couleur: const Color(0xFF3B4BB8),
          module: 'documents',
          chemin: Routes.documents,
        ),
      if (peutAnnonces)
        CarteStatistique(
          libelle: 'Annonces publiées',
          valeur: annoncesDuMois(annonces, maintenant),
          couleur: const Color(0xFF099955),
          module: 'annonces',
          chemin: Routes.versAnnonces(moisEnCours: true),
        ),
      if (peutPipeline)
        CarteStatistique(
          libelle: 'Projets en cours',
          valeur: mesProjets.where(estProjetEnCours).length,
          couleur: const Color(0xFF111928),
          module: 'projets',
          chemin: Routes.versPipeline(etape: 'projet'),
        ),
    ],
    projetsEnCours: peutPipeline ? mesProjets.where(estProjetEnCours).toList() : null,
    voitSprints: utilisateur.peut('client.pipeline.phases.details'),
    datesActivite: [
      ...requetes.map((r) => r.creeLe),
      ...heritesPourTableau.map((d) => d.creeLe),
      ...annonces.map((a) => a.creeLe),
      ...mesProjets.map((p) => p.creeLe),
    ],
    activites: activitesRecentes([
      for (final r in requetes.where((r) => r.creeLe != null))
        Activite(
          titre: r.sujet.isEmpty ? 'Nouvelle requête' : r.sujet,
          source: 'Requête · ${r.nomCreateur ?? 'Vous'}',
          couleur: const Color(0xFF099955),
          date: r.creeLe!,
          chemin: Routes.versConversation(r.id),
        ),
      for (final d in heritesPourTableau.where((d) => d.creeLe != null))
        Activite(
          titre: d.titre.isEmpty ? 'Nouveau document' : d.titre,
          source: 'Document · ${d.nomAuteur ?? 'Vous'}',
          couleur: const Color(0xFF3B4BB8),
          date: d.creeLe!,
          chemin: Routes.documents,
        ),
      for (final e in annonces.where((e) => e.creeLe != null))
        Activite(
          titre: e.titre.isEmpty ? 'Nouvelle annonce' : e.titre,
          source: 'Annonce · ${e.auteur?.nom ?? 'CNX 4.0'}',
          couleur: const Color(0xFFB4531F),
          date: e.creeLe!,
          chemin: Routes.versDetailAnnonce(e.id),
        ),
      for (final p in mesProjets.where((p) => p.creeLe != null))
        Activite(
          titre: p.nom,
          source: _sourceProjet(p),
          couleur: const Color(0xFF111928),
          date: p.creeLe!,
          chemin: Routes.versFicheProjet(p.id),
        ),
    ]),
    annoncesEnAvant: annoncesMisesEnAvant(annonces),
    anneauRequetes: peutSupport ? repartirRequetes(requetes, id) : null,
    anneauDocuments: peutDocuments ? repartirDocuments(documentsPourTableau) : null,
    requetesRecentes: peutSupport ? requetesRecentes(requetes) : null,
  );
});

// Avancement d'un projet du pipeline, chargé à part pour ne pas retarder le reste.
final avancementProjetProvider = FutureProvider.family<AvancementProjet?, int>((
  ref,
  idProjet,
) async {
  final resultat = await ref.read(depotTableauDeBordProvider).avancement(idProjet);
  return switch (resultat) {
    Succes(:final donnee) => donnee,
    Echec() => null,
  };
});

// « Projet · Réalisation », ou « Opportunité » et « Offre » pour les étapes commerciales.
String _sourceProjet(Projet projet) {
  if (projet.type == 'opportunite' || projet.statut == 'opportunite') return 'Opportunité';
  if (projet.type == 'offre' || projet.statut == 'evaluation') return 'Offre';
  return 'Projet · ${libelleStatutProjet(projet)}';
}
