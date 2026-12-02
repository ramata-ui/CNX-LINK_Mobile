import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/champ_recherche.dart';
import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../visite_guidee/cible_visite.dart';
import 'carte_affaire.dart';
import 'depot_pipeline.dart';
import 'regles_pipeline.dart';
import 'widgets/filtres_pipeline.dart';

// Pipeline d'affaires (maquette « 21 · Pipeline ») : recherche (affaire, client,
// membre, comme le site), une tuile par étape autorisée avec son nombre
// (Opportunités, Offres, Projets), les phases pour les projets, puis les cartes.
class EcranPipeline extends ConsumerStatefulWidget {
  const EcranPipeline({super.key, this.etapeInitiale});

  // Étape ouverte d'office (« Projet » depuis la carte « Projets en cours »), si le compte y a droit.
  final EtapePipeline? etapeInitiale;

  @override
  ConsumerState<EcranPipeline> createState() => _EcranPipelineState();
}

class _EcranPipelineState extends ConsumerState<EcranPipeline> {
  final _recherche = TextEditingController();
  late EtapePipeline? _etape = widget.etapeInitiale;
  String? _phase;

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final etapes = [
      for (final etape in EtapePipeline.values)
        if (utilisateur?.peut(etape.privilege) ?? false) etape,
    ];
    final voitBudget = utilisateur?.peut('client.pipeline.general.budget') ?? false;

    return ColoredBox(
      color: const Color(0xFFF4F6F5),
      child: Column(
        children: [
          const Entete(titre: "Pipeline d'affaires"),
          Expanded(
            child: AffichageAsynchrone(
              formeChargement: FormeSquelette.cartes,
              valeur: ref.watch(affairesProvider),
              surReessai: () => ref.invalidate(affairesProvider),
              contenu: (liste) {
                if (etapes.isEmpty) {
                  return const AffichageVide(
                    titre: 'Pipeline indisponible',
                    texte: "Votre compte n'a accès à aucune étape du pipeline.",
                  );
                }
                final trouvees = liste
                    .where((a) => correspondRecherche(a, _recherche.text))
                    .toList();
                final parEtape = {
                  for (final etape in etapes)
                    etape: trouvees.where((a) => etapeDe(a) == etape).toList(),
                };
                // Par défaut, la première étape qui contient des affaires, en partant des projets.
                final etape =
                    _etape ??
                    etapes.reversed.firstWhere(
                      (e) => parEtape[e]!.isNotEmpty,
                      orElse: () => etapes.last,
                    );
                final affairesEtape = parEtape[etape]!;
                final filtrees = etape == EtapePipeline.projet && _phase != null
                    ? affairesEtape.where((a) => a.statut == _phase).toList()
                    : affairesEtape;

                return RefreshIndicator(
                  color: CouleursCnx.primaire,
                  onRefresh: () => ref.refresh(affairesProvider.future),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      ChampRecherche(
                        controleur: _recherche,
                        indication: 'Rechercher une affaire, un client, un membre…',
                        surChangement: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      CibleVisite(
                        nom: 'etapes-pipeline',
                        child: TuilesEtapes(
                          etapes: etapes,
                          actuelle: etape,
                          comptes: {for (final e in etapes) e: parEtape[e]!.length},
                          surChoix: (e) => setState(() {
                            _etape = e;
                            _phase = null;
                          }),
                        ),
                      ),
                      if (etape == EtapePipeline.projet) ...[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(2, 16, 2, 8),
                          child: Text(
                            'Filtrer par phase',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                          ),
                        ),
                        CibleVisite(
                          nom: 'filtres-pipeline',
                          child: FiltrePhases(
                            affaires: affairesEtape,
                            phase: _phase,
                            surChoix: (phase) => setState(() => _phase = phase),
                          ),
                        ),
                      ],
                      Padding(
                        padding: const EdgeInsets.fromLTRB(2, 14, 2, 10),
                        child: Text(
                          '${filtrees.length} ${etape.libelle.toLowerCase()}'
                          '${filtrees.length > 1 ? 's' : ''}',
                          style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                        ),
                      ),
                      if (filtrees.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 30),
                          child: AffichageVide(
                            titre: 'Aucun élément disponible',
                            texte: _recherche.text.trim().isEmpty
                                ? 'Aucun élément ne vous est actuellement assigné.'
                                : 'Aucune affaire ne correspond à votre recherche.',
                          ),
                        )
                      else
                        for (final affaire in filtrees) ...[
                          CarteAffaire(affaire: affaire, voitBudget: voitBudget),
                          const SizedBox(height: 12),
                        ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
