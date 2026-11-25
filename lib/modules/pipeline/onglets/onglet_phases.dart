import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../composants/etats_affichage.dart';
import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/format/texte_html.dart';
import '../../../noyau/theme/couleurs.dart';
import '../depot_pipeline.dart';
import '../modeles_pipeline.dart';
import '../regles_pipeline.dart';
import 'bloc_fiche.dart';

// Onglet « Phases & sprints » : chaque phase avec son état. Avec le droit
// « détail des phases », ses sprints, leurs dates et leur état.
// Le serveur ne renvoie que les phases visibles par le client.
class OngletPhases extends ConsumerWidget {
  const OngletPhases({super.key, required this.idProjet, required this.voitSprints});

  final int idProjet;
  final bool voitSprints;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phases = ref.watch(phasesProvider(idProjet));
    final sprints = voitSprints
        ? ref.watch(sprintsProvider(idProjet)).value ?? const <SprintProjet>[]
        : const <SprintProjet>[];

    return AffichageAsynchrone(
      valeur: phases,
      surReessai: () => ref.invalidate(phasesProvider(idProjet)),
      contenu: (phases) => ListeOnglet(
        surRechargement: () {
          ref.invalidate(sprintsProvider(idProjet));
          return ref.refresh(phasesProvider(idProjet).future);
        },
        enfants: phases.isEmpty
            ? [
                const AffichageVide(
                  titre: 'Aucune phase',
                  texte: "Les phases du projet n'ont pas encore été définies.",
                ),
              ]
            : [
                for (final phase in phases)
                  _BlocPhase(
                    phase: phase,
                    sprints: sprints.where((s) => s.idPhase == phase.id).toList(),
                    voitSprints: voitSprints,
                  ),
              ],
      ),
    );
  }
}

class _BlocPhase extends StatelessWidget {
  const _BlocPhase({required this.phase, required this.sprints, required this.voitSprints});

  final Phase phase;
  final List<SprintProjet> sprints;
  final bool voitSprints;

  @override
  Widget build(BuildContext context) {
    final termines = sprints.where((s) => s.statut == 'termine').length;

    return BlocFiche(
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  phase.libelle,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              EtatColore(libelle: libelleEtat(phase.statut), couleur: couleurEtat(phase.statut)),
            ],
          ),
          if (phase.description != null) ...[
            const SizedBox(height: 4),
            Text(
              texteSansHtml(phase.description!),
              style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
            ),
          ],
          if (voitSprints && sprints.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              '$termines / ${sprints.length} sprints terminés',
              style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
            ),
            const SizedBox(height: 6),
            for (final sprint in sprints)
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F8F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sprint.nom,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          if (sprint.debut != null && sprint.fin != null)
                            Text(
                              '${FormatCnx.date(sprint.debut)} – ${FormatCnx.date(sprint.fin)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: CouleursCnx.texteSecondaire,
                              ),
                            ),
                        ],
                      ),
                    ),
                    EtatColore(
                      libelle: libelleEtat(sprint.statut),
                      couleur: couleurEtat(sprint.statut),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
