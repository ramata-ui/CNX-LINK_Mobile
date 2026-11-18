import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/theme/couleurs.dart';
import 'blocs/anneau_repartition.dart';
import 'blocs/bandeaux_accueil.dart';
import 'blocs/cartes_statistiques.dart';
import 'blocs/graphique_activite.dart';
import 'blocs/listes_recentes.dart';
import 'blocs/section_pipeline.dart';
import 'donnees_tableau_de_bord.dart';

// Tableau de bord (maquette « Accueil · Tableau de bord »), page d'arrivée après la connexion.
// Mêmes blocs que le tableau de bord du site web, chacun affiché selon les droits du compte.
// Tirer vers le bas recharge les données.
class EcranTableauDeBord extends ConsumerWidget {
  const EcranTableauDeBord({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final donnees = ref.watch(tableauDeBordProvider);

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
    const espace = SizedBox(height: 12);
    final completion = donnees.utilisateur.completionProfil;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        if (completion != null) AlerteProfil(pourcentage: completion),
        if (donnees.cartes.isNotEmpty) ...[CartesStatistiques(cartes: donnees.cartes), espace],
        if (donnees.projetsEnCours != null) ...[
          SectionPipeline(projets: donnees.projetsEnCours!, voitSprints: donnees.voitSprints),
          espace,
        ],
        GraphiqueActivite(dates: donnees.datesActivite),
        espace,
        if (donnees.anneauRequetes != null) ...[
          AnneauRepartition(
            titre: 'Requêtes par statut',
            tranches: donnees.anneauRequetes!,
            unite: 'requêtes',
            texteVide: 'Aucune donnée',
          ),
          espace,
        ],
        if (donnees.anneauDocuments != null) ...[
          AnneauRepartition(
            titre: 'Documents par catégorie',
            tranches: donnees.anneauDocuments!,
            unite: 'documents',
            texteVide: 'Aucun document',
          ),
          espace,
        ],
        ActivitesRecentes(activites: donnees.activites),
        if (donnees.requetesRecentes != null) ...[
          espace,
          RequetesRecentes(requetes: donnees.requetesRecentes!),
        ],
      ],
    );
  }
}
