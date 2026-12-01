import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/lecteur_video/lire_video.dart';
import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/theme/couleurs.dart';
import '../annonces/modeles_annonces.dart';
import '../visite_guidee/cible_visite.dart';
import '../visite_guidee/controleur_visites.dart';
import 'blocs/bandeaux_accueil.dart';
import 'blocs/barres_repartition.dart';
import 'blocs/carte_activite_semaine.dart';
import 'blocs/cartes_statistiques.dart';
import 'blocs/graphique_activite.dart';
import 'blocs/listes_recentes.dart';
import 'blocs/salutation_accueil.dart';
import 'blocs/section_pipeline.dart';
import 'donnees_tableau_de_bord.dart';
import 'ecran_video_mise_en_avant.dart';

// Tableau de bord, page d'arrivée après la connexion : salutation avec Linky,
// carte verte de l'activité de la semaine, puis des cartes blanches (chiffres,
// pipeline, courbe, répartitions, listes), chacune selon les droits du compte.
// Tirer vers le bas recharge les données.
class EcranTableauDeBord extends ConsumerStatefulWidget {
  const EcranTableauDeBord({super.key});

  @override
  ConsumerState<EcranTableauDeBord> createState() => _EcranTableauDeBordState();
}

class _EcranTableauDeBordState extends ConsumerState<EcranTableauDeBord> {
  int? _idUtilisateur;
  final _videosEtatVerifiees = <int>{};

  Annonce? _videoBienvenue(DonneesTableauDeBord donnees) {
    for (final annonce in donnees.annoncesEnAvant) {
      if (!annonce.estVideo || !annonce.titre.toLowerCase().contains('bienvenue')) continue;
      final url = annonce.urlMedia;
      final adresse = url == null ? null : Uri.tryParse(url);
      if (adresse != null && !estVideoHebergee(adresse)) return annonce;
    }
    return null;
  }

  void _verifierVideoBienvenue(DonneesTableauDeBord donnees) {
    if (_idUtilisateur != donnees.utilisateur.id) {
      _idUtilisateur = donnees.utilisateur.id;
      _videosEtatVerifiees.clear();
    }
    // Les annonces mises en avant ne sont plus affichées sur l'accueil : seule la
    // vidéo de bienvenue s'ouvre encore d'elle-même, une fois.
    final bienvenue = _videoBienvenue(donnees);
    if (bienvenue == null || !_videosEtatVerifiees.add(bienvenue.id)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_verifierEtatEtOuvrir(bienvenue));
    });
  }

  // La vidéo de bienvenue attend que la fenêtre d'accueil des visites guidées soit réglée.
  Future<void> _attendreVisitesLibres() async {
    bool libre(EtatVisites etat) => etat.pret && !etat.estOccupe;
    if (libre(ref.read(controleurVisitesProvider))) return;
    final fin = Completer<void>();
    final abonnement = ref.listenManual(controleurVisitesProvider, (_, etat) {
      if (libre(etat) && !fin.isCompleted) fin.complete();
    });
    await fin.future;
    abonnement.close();
  }

  Future<void> _verifierEtatEtOuvrir(Annonce annonce) async {
    final idUtilisateur = _idUtilisateur;
    if (!mounted || idUtilisateur == null) return;
    final preferences = ref.read(preferencesLocalesProvider);
    final dejaVue = await preferences.videoAnnonceVue(idUtilisateur, annonce.id);
    final ignoree = await preferences.videoAnnonceIgnoree(idUtilisateur, annonce.id);
    if (!mounted || _idUtilisateur != idUtilisateur || dejaVue || ignoree) return;
    await _attendreVisitesLibres();
    if (!mounted || _idUtilisateur != idUtilisateur) return;
    await _ouvrirVideoMiseEnAvant(annonce);
  }

  Future<void> _ouvrirVideoMiseEnAvant(Annonce annonce) async {
    final idUtilisateur = _idUtilisateur;
    final url = annonce.urlMedia;
    final adresse = url == null ? null : Uri.tryParse(url);
    if (!mounted || idUtilisateur == null || url == null || adresse == null) return;
    if (estVideoHebergee(adresse)) {
      await lireVideo(context, url: url, titre: annonce.titre);
      return;
    }
    final vueEnEntier = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => EcranVideoMiseEnAvant(annonce: annonce),
      ),
    );
    if (!mounted || _idUtilisateur != idUtilisateur) return;
    final preferences = ref.read(preferencesLocalesProvider);
    if (vueEnEntier == true) {
      await preferences.marquerVideoAnnonceVue(idUtilisateur, annonce.id);
    } else {
      await preferences.marquerVideoAnnonceIgnoree(idUtilisateur, annonce.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final donnees = ref.watch(tableauDeBordProvider);
    final valeur = donnees.value;
    if (valeur != null) {
      _verifierVideoBienvenue(valeur);
    }

    return Column(
      children: [
        const Entete(titre: 'Tableau de bord', avecMarque: true),
        Expanded(
          child: AffichageAsynchrone(
            formeChargement: FormeSquelette.tableauDeBord,
            valeur: donnees,
            surReessai: () => ref.invalidate(tableauDeBordProvider),
            contenu: (donnees) => RefreshIndicator(
              color: CouleursCnx.primaire,
              onRefresh: () {
                ref.invalidate(avancementProjetProvider);
                return ref.refresh(tableauDeBordProvider.future);
              },
              child: _Contenu(donnees: donnees),
            ),
          ),
        ),
      ],
    );
  }
}

class _Contenu extends StatelessWidget {
  const _Contenu({required this.donnees});

  final DonneesTableauDeBord donnees;

  @override
  Widget build(BuildContext context) {
    // Chaque partie est une carte blanche posée sur un fond vert-gris très clair.
    const espace = SizedBox(height: 16);
    final completion = donnees.utilisateur.completionProfil;

    return ColoredBox(
      color: const Color(0xFFF1F5F3),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SalutationAccueil(prenom: donnees.utilisateur.prenom),
          const SizedBox(height: 16),
          if (completion != null) AlerteProfil(pourcentage: completion),
          CarteActiviteSemaine(dates: donnees.datesActivite),
          espace,
          if (donnees.cartes.isNotEmpty) ...[
            CibleVisite(
              nom: 'tableau-indicateurs',
              child: CartesStatistiques(cartes: donnees.cartes),
            ),
            espace,
          ],
          if (donnees.projetsEnCours != null) ...[
            CibleVisite(
              nom: 'tableau-pipeline',
              child: SectionPipeline(
                projets: donnees.projetsEnCours!,
                voitSprints: donnees.voitSprints,
              ),
            ),
            espace,
          ],
          CibleVisite(
            nom: 'tableau-graphiques',
            child: GraphiqueActivite(dates: donnees.datesActivite),
          ),
          espace,
          if (donnees.anneauRequetes != null) ...[
            BarresRepartition(
              titre: 'Requêtes par statut',
              tranches: donnees.anneauRequetes!,
              texteVide: 'Aucune donnée',
            ),
            espace,
          ],
          if (donnees.anneauDocuments != null) ...[
            BarresRepartition(
              titre: 'Documents par catégorie',
              tranches: donnees.anneauDocuments!,
              texteVide: 'Aucun document',
            ),
            espace,
          ],
          if (donnees.requetesRecentes != null) ...[
            RequetesRecentes(requetes: donnees.requetesRecentes!),
            espace,
          ],
          CibleVisite(
            nom: 'tableau-activite',
            child: ActivitesRecentes(activites: donnees.activites),
          ),
        ],
      ),
    );
  }
}
