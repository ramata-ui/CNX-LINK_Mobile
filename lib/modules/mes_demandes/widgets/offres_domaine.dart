import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../composants/messages.dart';
import '../../../noyau/api/resultat.dart';
import '../../../noyau/navigation/routes.dart';
import '../../../noyau/session/privileges.dart';
import '../../../noyau/session/utilisateur.dart';
import '../../pipeline/depot_pipeline.dart';
import '../../pipeline/modeles_pipeline.dart';
import '../../pipeline/regles_pipeline.dart' as pipeline;
import '../../support/depot_support.dart';
import '../../support/modeles_support.dart';
import '../../support/regles_support.dart' as support;
import '../depot_mes_demandes.dart';
import '../feuille_demande_offre.dart';
import '../modeles_mes_demandes.dart';
import '../regles_mes_demandes.dart';
import 'elements_mes_demandes.dart';

// Offres d'un domaine : « Vos offres en cours » (suivi de la demande, puis de
// l'élément du pipeline qui en est né), puis les autres offres du domaine.
class OffresDomaine extends ConsumerWidget {
  const OffresDomaine({
    super.key,
    required this.domaine,
    required this.idsOffresEnCours,
    required this.utilisateur,
  });

  final DomaineCapacite domaine;
  final Set<int> idsOffresEnCours;
  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requetes = ref.watch(requetesProvider).value ?? const <RequeteSupport>[];
    final affaires = ref.watch(affairesProvider).value ?? const <AffairePipeline>[];
    if (domaine.offres.isEmpty) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('OFFRES DU DOMAINE', style: styleTitreSectionDemandes),
          SizedBox(height: 8),
          Text(
            'Aucune offre publiée pour ce domaine pour le moment.',
            style: TextStyle(fontSize: 13.5, color: CouleursDemandes.secondaire),
          ),
        ],
      );
    }
    final enCours = offresEnCours(domaine, idsOffresEnCours, requetes);
    final autres = domaine.offres.where((o) => !enCours.contains(o)).toList();
    final peutDemander = utilisateur.peut('client.home.domains.request-offer');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (enCours.isNotEmpty) ...[
          const Text('VOS OFFRES EN COURS', style: styleTitreSectionDemandes),
          const SizedBox(height: 2),
          for (final offre in enCours)
            _LigneOffreEnCours(
              offre: offre,
              suivi: suiviOffre(offre, requetes, affaires),
              utilisateur: utilisateur,
            ),
          const SizedBox(height: 16),
        ],
        if (autres.isNotEmpty) ...[
          Text(
            enCours.isEmpty ? 'OFFRES DU DOMAINE' : 'AUTRES OFFRES DU DOMAINE',
            style: styleTitreSectionDemandes,
          ),
          const SizedBox(height: 2),
          for (final offre in autres)
            LigneOffre(
              offre: offre,
              pastilles: [
                offre.disponible
                    ? const PastilleDemande('Disponible', ton: TonPastille.vert)
                    : const PastilleDemande('Indisponible'),
              ],
              actions: [
                if (peutDemander)
                  BoutonLigneDemandes(
                    libelle: 'Faire une demande',
                    plein: true,
                    surAppui: () => ouvrirDemandeOffre(context, ref, domaine, offre),
                  ),
              ],
            ),
        ],
      ],
    );
  }
}

// Ligne d'une offre : nom (description au toucher du « i ») et pastilles à
// gauche, actions à droite ; plusieurs actions passent dessous.
class LigneOffre extends StatelessWidget {
  const LigneOffre({
    super.key,
    required this.offre,
    required this.pastilles,
    required this.actions,
  });

  final OffreCapacite offre;
  final List<Widget> pastilles;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final aDroite = actions.length == 1;
    final infos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                offre.libelle,
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
              ),
            ),
            if (offre.description.isNotEmpty)
              IconButton(
                tooltip: "À propos de l'offre",
                visualDensity: VisualDensity.compact,
                onPressed: () => _decrire(context),
                icon: const Icon(
                  Icons.info_outline_rounded,
                  size: 17,
                  color: CouleursDemandes.titreSection,
                ),
              ),
          ],
        ),
        if (pastilles.isNotEmpty) ...[
          const SizedBox(height: 3),
          Wrap(spacing: 6, runSpacing: 4, children: pastilles),
        ],
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFEEF0F3))),
      ),
      child: aDroite
          ? Row(
              children: [
                Expanded(child: infos),
                const SizedBox(width: 10),
                actions.first,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                infos,
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 6, children: actions),
                ],
              ],
            ),
    );
  }

  void _decrire(BuildContext context) => showDialog<void>(
    context: context,
    builder: (contexte) => AlertDialog(
      backgroundColor: Colors.white,
      title: Text(offre.libelle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      content: Text(offre.description, style: const TextStyle(fontSize: 13.5, height: 1.5)),
      actions: [
        TextButton(onPressed: () => Navigator.of(contexte).pop(), child: const Text('Fermer')),
      ],
    ),
  );
}

class _LigneOffreEnCours extends ConsumerWidget {
  const _LigneOffreEnCours({required this.offre, required this.suivi, required this.utilisateur});

  final OffreCapacite offre;
  final ({List<RequeteSupport> demandes, List<AffairePipeline> elements}) suivi;
  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (suivi.elements.isEmpty) {
      final derniere = suivi.demandes.firstOrNull;
      return LigneOffre(
        offre: offre,
        pastilles: [
          PastilleDemande(
            derniere == null ? 'Envoyée' : support.libelleStatut(derniere.statut),
            ton: TonPastille.alerte,
          ),
        ],
        actions: [
          BoutonLigneDemandes(
            libelle: 'Voir la demande',
            // Requêtes « Soumises » filtrées sur l'offre (son nom est dans le sujet).
            surAppui: () => context.push(
              Routes.versRequetes(
                onglet: support.OngletRequetes.soumises.name,
                recherche: offre.libelle,
              ),
            ),
          ),
        ],
      );
    }
    return LigneOffre(
      offre: offre,
      pastilles: [
        for (final affaire in suivi.elements) ...[
          _pastilleEtape(affaire),
          if (_offreAValider(affaire))
            const PastilleDemande('En attente de validation')
          else if (pipeline.etapeDe(affaire) == pipeline.EtapePipeline.offre)
            const PastilleDemande('Offre validée', ton: TonPastille.vert),
        ],
      ],
      actions: [
        for (final affaire in suivi.elements) ...[
          if (_offreAValider(affaire) &&
              utilisateur.peut('client.home.domains.validate-offer') &&
              affaire.idClientPrincipal == utilisateur.id)
            BoutonLigneDemandes(
              libelle: "Valider l'offre",
              plein: true,
              surAppui: () => _validerOffre(context, ref, affaire),
            ),
          if (utilisateur.peut(pipeline.etapeDe(affaire).privilege))
            BoutonLigneDemandes(
              libelle: switch (pipeline.etapeDe(affaire)) {
                pipeline.EtapePipeline.opportunite => "Voir l'opportunité",
                pipeline.EtapePipeline.offre => "Voir l'offre",
                pipeline.EtapePipeline.projet => 'Voir le projet',
              },
              surAppui: () => context.push(Routes.versFicheProjet(affaire.id)),
            ),
        ],
      ],
    );
  }

  bool _offreAValider(AffairePipeline affaire) =>
      pipeline.etapeDe(affaire) == pipeline.EtapePipeline.offre && affaire.offreValideeLe == null;

  // « Étape · statut », l'étape seule quand le statut porte le même nom.
  Widget _pastilleEtape(AffairePipeline affaire) {
    final etape = pipeline.etapeDe(affaire);
    final statut = pipeline.libelleStatut(affaire.statut);
    final libelle = etape.libelle.toLowerCase() == statut.trim().toLowerCase()
        ? etape.libelle
        : '${etape.libelle} · $statut';
    return PastilleDemande(
      libelle,
      ton: etape == pipeline.EtapePipeline.projet ? TonPastille.vert : TonPastille.alerte,
    );
  }

  // Même confirmation que la fiche du pipeline.
  Future<void> _validerOffre(BuildContext context, WidgetRef ref, AffairePipeline affaire) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (contexte) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text("Valider l'offre"),
        content: Text(
          "Confirmez-vous la validation de l'offre « ${affaire.nom} » ? Elle passera alors au statut suivant.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexte).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(contexte).pop(true),
            child: const Text('Valider'),
          ),
        ],
      ),
    );
    if (confirme != true) return;
    final resultat = await ref.read(depotPipelineProvider).validerOffre(affaire.id);
    if (!context.mounted) return;
    switch (resultat) {
      case Succes():
        afficherMessage(context, 'Offre validée.');
        ref.invalidate(affairesProvider);
        ref.invalidate(catalogueCapacitesProvider);
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }
}
