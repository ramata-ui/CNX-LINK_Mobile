import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/defilement.dart';
import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../visite_guidee/cible_visite.dart';
import 'carte_affaire.dart';
import 'depot_pipeline.dart';
import 'modeles_pipeline.dart';
import 'regles_pipeline.dart';

// Pipeline d'affaires (maquettes « Pipeline · Manager » et « Pipeline · Collaborateur ») :
// un onglet par étape autorisée (Opportunité, Offre, Projet), un filtre par phase
// pour les projets, puis la liste des cartes. Un seul onglet visible : pas de barre d'onglets.
class EcranPipeline extends ConsumerStatefulWidget {
  const EcranPipeline({super.key, this.etapeInitiale});

  // Étape ouverte d'office (« Projet » depuis la carte « Projets en cours »), si le compte y a droit.
  final EtapePipeline? etapeInitiale;

  @override
  ConsumerState<EcranPipeline> createState() => _EcranPipelineState();
}

class _EcranPipelineState extends ConsumerState<EcranPipeline> {
  late EtapePipeline? _etape = widget.etapeInitiale;
  String? _phase;

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final etapes = [
      for (final etape in EtapePipeline.values)
        if (utilisateur?.peut(etape.privilege) ?? false) etape,
    ];
    final voitBudget = utilisateur?.peut('client.pipeline.general.budget') ?? false;
    final affaires = ref.watch(affairesProvider);

    return Column(
      children: [
        const Entete(titre: "Pipeline d'affaires"),
        Expanded(
          child: AffichageAsynchrone(
            formeChargement: FormeSquelette.cartes,
            valeur: affaires,
            surReessai: () => ref.invalidate(affairesProvider),
            contenu: (liste) {
              if (etapes.isEmpty) {
                return const AffichageVide(
                  titre: 'Pipeline indisponible',
                  texte: "Votre compte n'a accès à aucune étape du pipeline.",
                );
              }
              final parEtape = {
                for (final etape in etapes) etape: liste.where((a) => etapeDe(a) == etape).toList(),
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

              return Column(
                children: [
                  if (etapes.length > 1)
                    CibleVisite(
                      nom: 'etapes-pipeline',
                      child: _BarreEtapes(
                        etapes: etapes,
                        actuelle: etape,
                        comptes: {for (final e in etapes) e: parEtape[e]!.length},
                        surChoix: (e) => setState(() {
                          _etape = e;
                          _phase = null;
                        }),
                      ),
                    )
                  else
                    _TitreEtapeUnique(etape: etape, nombre: affairesEtape.length),
                  Expanded(
                    child: RefreshIndicator(
                      color: CouleursCnx.primaire,
                      onRefresh: () => ref.refresh(affairesProvider.future),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        children: [
                          if (etape == EtapePipeline.projet)
                            CibleVisite(
                              nom: 'filtres-pipeline',
                              child: _FiltrePhases(
                                affaires: affairesEtape,
                                phase: _phase,
                                surChoix: (phase) => setState(() => _phase = phase),
                              ),
                            ),
                          const SizedBox(height: 10),
                          Text.rich(
                            TextSpan(
                              text: '${filtrees.length} élément${filtrees.length > 1 ? 's' : ''}  ',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                              children: [
                                TextSpan(
                                  text: _phase == null
                                      ? 'aucun filtre actif'
                                      : filtresPhase.firstWhere((f) => f.cle == _phase).libelle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w400,
                                    color: CouleursCnx.texteSecondaire,
                                  ),
                                ),
                              ],
                            ),
                            style: const TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          if (filtrees.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 40),
                              child: AffichageVide(
                                titre: 'Aucun élément disponible',
                                texte: 'Aucun élément ne vous est actuellement assigné.',
                              ),
                            )
                          else
                            for (final affaire in filtrees) ...[
                              CarteAffaire(affaire: affaire, voitBudget: voitBudget),
                              const SizedBox(height: 12),
                            ],
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BarreEtapes extends StatelessWidget {
  const _BarreEtapes({
    required this.etapes,
    required this.actuelle,
    required this.comptes,
    required this.surChoix,
  });

  final List<EtapePipeline> etapes;
  final EtapePipeline actuelle;
  final Map<EtapePipeline, int> comptes;
  final ValueChanged<EtapePipeline> surChoix;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: CouleursCnx.surface,
      child: Row(
        children: [
          for (final etape in etapes)
            Expanded(
              child: InkWell(
                onTap: () => surChoix(etape),
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: etape == actuelle ? CouleursCnx.primaireVif : CouleursCnx.bordure,
                        width: etape == actuelle ? 2.5 : 1,
                      ),
                    ),
                  ),
                  child: Text(
                    '${etape.libelle} ${comptes[etape]}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: etape == actuelle ? CouleursCnx.texte : CouleursCnx.texteSecondaire,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TitreEtapeUnique extends StatelessWidget {
  const _TitreEtapeUnique({required this.etape, required this.nombre});

  final EtapePipeline etape;
  final int nombre;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: CouleursCnx.surface,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Text(
        '${etape.libelle} $nombre',
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    );
  }
}

// Pastilles « Toutes », « Initialisation », « Réalisation »… avec leur nombre.
class _FiltrePhases extends StatelessWidget {
  const _FiltrePhases({required this.affaires, required this.phase, required this.surChoix});

  final List<AffairePipeline> affaires;
  final String? phase;
  final ValueChanged<String?> surChoix;

  @override
  Widget build(BuildContext context) {
    Widget pastille(String libelle, int nombre, String? valeur) {
      final actif = phase == valeur;
      return ElementDefilant(
        constructeur: (reveler) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text('$libelle $nombre'),
            selected: actif,
            showCheckmark: false,
            onSelected: (_) {
              reveler();
              surChoix(valeur);
            },
            labelStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: actif ? Colors.white : CouleursCnx.texte,
            ),
            selectedColor: CouleursCnx.texte,
            backgroundColor: CouleursCnx.surface,
            side: BorderSide(color: actif ? CouleursCnx.texte : CouleursCnx.bordure),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          pastille('Toutes', affaires.length, null),
          for (final filtre in filtresPhase)
            pastille(
              filtre.libelle,
              affaires.where((a) => a.statut == filtre.cle).length,
              filtre.cle,
            ),
        ],
      ),
    );
  }
}
