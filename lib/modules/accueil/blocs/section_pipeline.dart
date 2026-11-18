import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../composants/pastille_statut.dart';
import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';
import '../calculs_tableau_de_bord.dart';
import '../donnees_tableau_de_bord.dart';
import '../modeles_tableau_de_bord.dart';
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
      avecMarge: false,
      action: projets.length > _nombreMax
          ? _LienVoirTout(surAppui: () => context.go(Routes.pipeline))
          : null,
      enfant: projets.isEmpty
          ? const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TexteVide('Aucun projet en cours.'),
            )
          : Column(
              children: [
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

    return InkWell(
      onTap: () => context.push(Routes.versFicheProjet(projet.id)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFF1F2F4))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    projet.nom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                PastilleStatut(
                  libelle: libelleStatutProjet(projet),
                  fond: enRealisation ? CouleursCnx.primaireClair : CouleursCnx.fondAvatar,
                  texte: enRealisation ? CouleursCnx.primaire : CouleursCnx.texteAvatar,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              ['Prochaine étape : ${etapeSuivante(projet)}', ?resume].join(' · '),
              style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
            ),
            if (pourcentage != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: pourcentage / 100,
                        minHeight: 6,
                        backgroundColor: const Color(0xFFEEF0F2),
                        color: _couleurAvancement(pourcentage),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$pourcentage %',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LienVoirTout extends StatelessWidget {
  const _LienVoirTout({required this.surAppui});

  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: surAppui,
      style: TextButton.styleFrom(foregroundColor: CouleursCnx.primaire),
      child: const Text('Voir tout', style: TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}
