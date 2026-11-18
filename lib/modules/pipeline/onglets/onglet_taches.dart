import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../composants/etats_affichage.dart';
import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/theme/couleurs.dart';
import '../depot_pipeline.dart';
import '../modeles_pipeline.dart';
import '../regles_pipeline.dart';
import 'bloc_fiche.dart';

// Onglet « Tâches » : tâches regroupées par sprint, avec leurs sous-tâches,
// leur état, leur échéance et la personne responsable. Lecture seule côté client.
class OngletTaches extends ConsumerWidget {
  const OngletTaches({super.key, required this.idProjet, required this.membres});

  final int idProjet;
  final List<MembreProjet> membres;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taches = ref.watch(tachesProvider(idProjet));
    final sprints = ref.watch(sprintsProvider(idProjet)).value ?? const <SprintProjet>[];
    final nomsMembres = {for (final m in membres) m.id: m.nom};

    return AffichageAsynchrone(
      valeur: taches,
      surReessai: () => ref.invalidate(tachesProvider(idProjet)),
      contenu: (taches) {
        final principales = taches.where((t) => t.idParent == null).toList();
        // Ordre des sprints, puis tâches sans sprint connu.
        final groupes = <({String titre, List<Tache> taches})>[
          for (final sprint in sprints)
            if (principales.any((t) => t.idSprint == sprint.id))
              (
                titre: sprint.nom,
                taches: principales.where((t) => t.idSprint == sprint.id).toList(),
              ),
          if (principales.any((t) => !sprints.any((s) => s.id == t.idSprint)))
            (
              titre: 'Autres tâches',
              taches: principales.where((t) => !sprints.any((s) => s.id == t.idSprint)).toList(),
            ),
        ];

        return ListeOnglet(
          surRechargement: () {
            ref.invalidate(sprintsProvider(idProjet));
            return ref.refresh(tachesProvider(idProjet).future);
          },
          enfants: groupes.isEmpty
              ? [
                  const AffichageVide(
                    titre: 'Aucune tâche',
                    texte: "Aucune tâche n'est visible pour ce projet.",
                  ),
                ]
              : [
                  for (final groupe in groupes)
                    BlocFiche(
                      intitule: groupe.titre,
                      enfant: Column(
                        children: [
                          for (final tache in groupe.taches) ...[
                            _LigneTache(
                              tache: tache,
                              responsable: nomsMembres[tache.idResponsable],
                            ),
                            for (final sous in taches.where((t) => t.idParent == tache.id))
                              Padding(
                                padding: const EdgeInsets.only(left: 24),
                                child: _LigneTache(
                                  tache: sous,
                                  responsable: nomsMembres[sous.idResponsable],
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                ],
        );
      },
    );
  }
}

class _LigneTache extends StatelessWidget {
  const _LigneTache({required this.tache, this.responsable});

  final Tache tache;
  final String? responsable;

  @override
  Widget build(BuildContext context) {
    final terminee = tache.terminee || tache.statut == 'termine';
    final enRetard =
        !terminee && tache.echeance != null && tache.echeance!.isBefore(DateTime.now());
    final infos = [
      ?responsable,
      if (tache.echeance != null) 'échéance ${FormatCnx.date(tache.echeance)}',
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            terminee ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 20,
            color: terminee ? CouleursCnx.primaireVif : CouleursCnx.texteSecondaire,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tache.libelle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    decoration: terminee ? TextDecoration.lineThrough : null,
                    color: terminee ? CouleursCnx.texteSecondaire : CouleursCnx.texte,
                  ),
                ),
                if (infos.isNotEmpty)
                  Text(
                    infos.join(' · '),
                    style: TextStyle(
                      fontSize: 12,
                      color: enRetard ? CouleursCnx.erreur : CouleursCnx.texteSecondaire,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          EtatColore(
            libelle: libelleEtat(terminee ? 'termine' : tache.statut ?? 'a_faire'),
            couleur: couleurEtat(terminee ? 'termine' : tache.statut),
          ),
        ],
      ),
    );
  }
}
