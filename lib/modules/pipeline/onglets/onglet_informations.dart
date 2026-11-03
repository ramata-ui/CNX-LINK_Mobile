import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../composants/pastille_statut.dart';
import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/theme/couleurs.dart';
import '../depot_pipeline.dart';
import '../modeles_pipeline.dart';
import '../regles_pipeline.dart';
import 'bloc_fiche.dart';

// Onglet « Informations générales » : étape et statut, client, montant,
// avancement et phases, équipe mise en avant, description.
class OngletInformations extends ConsumerWidget {
  const OngletInformations({super.key, required this.affaire, required this.voitBudget, required this.voitPhases});

  final AffairePipeline affaire;
  final bool voitBudget;
  final bool voitPhases;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phases = voitPhases ? ref.watch(phasesProvider(affaire.id)).value ?? const <Phase>[] : const <Phase>[];
    final sprints = voitPhases ? ref.watch(sprintsProvider(affaire.id)).value ?? const <SprintProjet>[] : const <SprintProjet>[];
    final pourcentage = avancement(affaire, sprints);
    final couleurs = couleursStatut(affaire.statut);
    final equipe = membresMisEnAvant(affaire.membres);
    final courante = phaseCourante(phases);

    final details = <(String, String)>[
      if (affaire.client != null) ('Client', affaire.client!),
      if (voitBudget) ('Montant', montant(affaire.budget)),
      if (affaire.categorie != null) ('Type de projet', affaire.categorie!),
      if (affaire.referent != null) ('Référent', '${affaire.referent} (équipe CNX Link)'),
      if (affaire.dateFin != null) ('Échéance', FormatCnx.dateLongue(affaire.dateFin!)),
      if (affaire.priorite != null) ('Priorité', affaire.priorite!),
    ];

    return ListeOnglet(
      surRechargement: () {
        ref.invalidate(phasesProvider(affaire.id));
        ref.invalidate(sprintsProvider(affaire.id));
        return ref.refresh(affaireProvider(affaire.id).future);
      },
      enfants: [
        BlocFiche(
          enfant: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    etapeDe(affaire).libelle.toUpperCase(),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: Color(0xFF4B5563)),
                  ),
                  const Spacer(),
                  PastilleStatut(libelle: libelleStatut(affaire.statut), fond: couleurs.fond, texte: couleurs.texte),
                ],
              ),
              for (final (libelle, valeur) in details)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 110,
                        child: Text(libelle, style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire)),
                      ),
                      Expanded(child: Text(valeur, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (pourcentage != null)
          BlocFiche(
            intitule: 'Progression — $pourcentage %${courante == null ? '' : ' · phase $courante'}',
            enfant: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pourcentage / 100,
                    minHeight: 8,
                    color: CouleursCnx.primaireVif,
                    backgroundColor: const Color(0xFFEEF0F2),
                  ),
                ),
                for (final phase in phases)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        Expanded(child: Text(phase.libelle, style: const TextStyle(fontSize: 13, color: Color(0xFF354155)))),
                        EtatColore(libelle: libelleEtat(phase.statut), couleur: couleurEtat(phase.statut)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (equipe.isNotEmpty)
          BlocFiche(
            intitule: 'Équipe assignée',
            enfant: Column(
              children: [
                for (final membre in equipe)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 17,
                          backgroundColor: CouleursCnx.fondAvatar,
                          child: Text(
                            FormatCnx.initiales(membre.nom),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: CouleursCnx.texteAvatar),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(membre.nom, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                              if (membre.role != null)
                                Text(membre.role!, style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (affaire.description != null)
          BlocFiche(
            intitule: 'Description',
            enfant: Text(texteSansHtml(affaire.description!), style: const TextStyle(fontSize: 14, height: 1.45)),
          ),
      ],
    );
  }
}
