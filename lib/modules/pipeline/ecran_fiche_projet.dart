import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_pipeline.dart';
import 'modeles_pipeline.dart';
import 'onglets/onglet_cycle.dart';
import 'onglets/onglet_documents.dart';
import 'onglets/onglet_echanges.dart';
import 'onglets/onglet_informations.dart';
import 'onglets/onglet_phases.dart';
import 'onglets/onglet_rendez_vous.dart';
import 'onglets/onglet_taches.dart';
import 'regles_pipeline.dart';

// Fiche d'une affaire (maquette « Fiche projet ») : le nom de l'affaire en
// titre, les onglets collés sous l'en-tête (un par privilège du compte, comme
// sur le site web), puis leur contenu sur toute la hauteur. Les onglets Cycle, Phases et Tâches n'existent
// que pour un projet ; une offre n'a que ses documents. Le bouton de l'en-tête
// ouvre une nouvelle requête rattachée à l'affaire.
class EcranFicheProjet extends ConsumerWidget {
  const EcranFicheProjet({super.key, required this.idProjet});

  final int idProjet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final affaire = ref.watch(affaireProvider(idProjet));
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      body: Column(
        children: [
          Entete(
            titre: affaire.value?.nom ?? 'Fiche projet',
            avecRetour: true,
            action:
                (utilisateur?.peut('client.pipeline.general.support-request') ?? false) &&
                    utilisateur!.peut('client.support.create')
                ? BoutonRond(
                    icone: Icons.support_agent_rounded,
                    libelle: 'Nouvelle requête',
                    surAppui: () => context.push(Routes.versNouvelleRequete(idProjet: idProjet)),
                  )
                : null,
          ),
          Expanded(
            child: AffichageAsynchrone(
              formeChargement: FormeSquelette.fiche,
              valeur: affaire,
              surReessai: () => ref.invalidate(affaireProvider(idProjet)),
              contenu: (affaire) => utilisateur == null
                  ? const AffichageChargement(forme: FormeSquelette.fiche)
                  : _Onglets(affaire: affaire, utilisateur: utilisateur),
            ),
          ),
        ],
      ),
    );
  }
}

class _Onglets extends StatelessWidget {
  const _Onglets({required this.affaire, required this.utilisateur});

  final AffairePipeline affaire;
  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context) {
    final etape = etapeDe(affaire);
    final estProjet = etape == EtapePipeline.projet;
    final peut = utilisateur.peut;

    final onglets = <({String libelle, Widget contenu})>[
      if (peut('client.pipeline.general'))
        (
          libelle: 'Informations générales',
          contenu: OngletInformations(
            affaire: affaire,
            voitBudget: peut('client.pipeline.general.budget'),
            voitPhases: estProjet && peut('client.pipeline.phases'),
            // Seul le client principal valide une offre, une seule fois.
            peutValiderOffre:
                etape == EtapePipeline.offre &&
                affaire.idClientPrincipal == utilisateur.id &&
                affaire.offreValideeLe == null &&
                peut('client.pipeline.offer-validation'),
          ),
        ),
      if (estProjet && peut('client.pipeline.cycle'))
        (libelle: "Cycle d'affaire", contenu: OngletCycle(affaire: affaire)),
      if (estProjet && peut('client.pipeline.phases'))
        (
          libelle: 'Phases & sprints',
          contenu: OngletPhases(
            idProjet: affaire.id,
            voitSprints: peut('client.pipeline.phases.details'),
          ),
        ),
      if (estProjet && peut('client.pipeline.tasks'))
        (libelle: 'Tâches', contenu: OngletTaches(idProjet: affaire.id, membres: affaire.membres)),
      if ((estProjet || etape == EtapePipeline.offre) && peut('client.pipeline.documents'))
        (
          libelle: estProjet ? 'Documents Généraux' : 'Documents',
          contenu: OngletDocuments(
            affaire: affaire,
            peutTelecharger: peut('client.pipeline.documents.download'),
            peutDeposer: peut('client.pipeline.documents.upload'),
          ),
        ),
      if (peut('client.pipeline.appointments'))
        (
          libelle: 'Rendez-vous',
          contenu: OngletRendezVous(
            affaire: affaire,
            peutReserver: peut('client.pipeline.appointments.book'),
            peutOuvrir: peut('client.appointments.detail'),
          ),
        ),
      if (affaire.idDiscussion != null && peut('client.pipeline.exchanges'))
        (
          libelle: 'Échanges',
          contenu: OngletEchanges(
            idDiscussion: affaire.idDiscussion!,
            idUtilisateur: utilisateur.id,
            droits: DroitsEchanges(
              ecrire: peut('client.pipeline.exchanges.send'),
              joindre: peut('client.pipeline.exchanges.attach'),
              telecharger: peut('client.pipeline.exchanges.download'),
              modifierSiens: peut('client.pipeline.exchanges.edit'),
              supprimerSiens: peut('client.pipeline.exchanges.delete'),
            ),
          ),
        ),
    ];

    if (onglets.isEmpty) {
      return const AffichageVide(
        titre: 'Fiche indisponible',
        texte: "Votre compte n'a accès à aucune rubrique de cette fiche.",
      );
    }

    // Rubriques en pilules (la choisie teintée de vert) sur fond blanc, collées
    // à l'en-tête : plus de carte résumé, ses informations sont dans le premier onglet.
    return DefaultTabController(
      length: onglets.length,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(bottom: 8),
            decoration: const BoxDecoration(
              color: CouleursCnx.surface,
              border: Border(bottom: BorderSide(color: Color(0xFFEEF0F3))),
            ),
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              labelColor: const Color(0xFF0F5B36),
              unselectedLabelColor: CouleursCnx.texte,
              labelStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              unselectedLabelStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
              indicator: BoxDecoration(
                color: CouleursCnx.primaireClair,
                borderRadius: BorderRadius.circular(18),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              splashBorderRadius: BorderRadius.circular(18),
              tabs: [
                for (final onglet in onglets)
                  Tab(
                    height: 38,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(onglet.libelle),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ColoredBox(
              color: CouleursCnx.surface,
              child: TabBarView(children: [for (final onglet in onglets) onglet.contenu]),
            ),
          ),
        ],
      ),
    );
  }
}
