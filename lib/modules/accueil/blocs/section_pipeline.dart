import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../composants/pastille_statut.dart';
import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';
import '../calculs_tableau_de_bord.dart';
import '../donnees_tableau_de_bord.dart';
import '../modeles_tableau_de_bord.dart';
import 'ligne_tableau.dart';
import 'section_tableau.dart';

// « Pipeline d'affaires » : projets en cours (Initialisation, Réalisation),
// avec l'étape suivante et l'avancement des sprints quand le compte peut les voir.
class SectionPipeline extends StatelessWidget {
  const SectionPipeline({super.key, required this.projets, required this.voitSprints});

  final List<Projet> projets;
  final bool voitSprints;

  // Comme le site web, qui pagine par quatre : on montre les quatre premiers.
  static const _nombreMax = 4;

  @override
  Widget build(BuildContext context) {
    return SectionTableau(
      titre: "Pipeline d'affaires",
      action: projets.length > _nombreMax
          ? LienVoirTout(surAppui: () => context.go(Routes.pipeline))
          : null,
      enfant: projets.isEmpty
          ? const TexteVide('Aucun projet en cours.')
          : ListeTableau(
              lignes: [
                for (final projet in projets.take(_nombreMax))
                  _LigneProjet(projet: projet, voitSprints: voitSprints),
              ],
            ),
    );
  }
}

class _LigneProjet extends ConsumerWidget {
  const _LigneProjet({required this.projet, required this.voitSprints});

  final Projet projet;
  final bool voitSprints;

  static Color _couleurAvancement(int pourcentage) => switch (pourcentage) {
    < 25 => const Color(0xFFEF4444),
    < 50 => const Color(0xFFF97316),
    < 75 => const Color(0xFFEAB308),
    _ => const Color(0xFF099955),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avancement = voitSprints ? ref.watch(avancementProjetProvider(projet.id)).value : null;
    final sprints = avancement?.sprintsVisibles ?? const <Sprint>[];
    final pourcentage = pourcentageSprints(sprints);
    final resume = resumeSprints(sprints);
    final enRealisation = projet.statut == 'realisation';

    return LigneTableau(
      icone: Icons.work_outline_rounded,
      couleur: enRealisation ? CouleursCnx.primaire : CouleursCnx.texteAvatar,
      titre: projet.nom,
      sousTitre: ['Prochaine étape : ${etapeSuivante(projet)}', ?resume].join(' · '),
      droite: PastilleStatut(
        libelle: libelleStatutProjet(projet),
        fond: enRealisation ? CouleursCnx.primaireClair : CouleursCnx.fondAvatar,
        texte: enRealisation ? CouleursCnx.primaire : CouleursCnx.texteAvatar,
      ),
      dessous: pourcentage == null
          ? null
          : _BarreAvancement(pourcentage: pourcentage, couleur: _couleurAvancement(pourcentage)),
      surAppui: () => context.push(Routes.versFicheProjet(projet.id)),
    );
  }
}

class _BarreAvancement extends StatelessWidget {
  const _BarreAvancement({required this.pourcentage, required this.couleur});

  final int pourcentage;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: pourcentage / 100,
              minHeight: 5,
              backgroundColor: const Color(0xFFE9ECEF),
              color: couleur,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text('$pourcentage %', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      ],
    );
  }
}
