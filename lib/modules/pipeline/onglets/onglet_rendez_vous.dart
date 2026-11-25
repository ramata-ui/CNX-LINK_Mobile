import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../composants/defilement.dart';
import '../../../composants/etats_affichage.dart';
import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';
import '../../rendez_vous/carte_rendez_vous.dart';
import '../../rendez_vous/depot_rendez_vous.dart';
import '../../rendez_vous/regles_rendez_vous.dart';
import '../modeles_pipeline.dart';
import 'bloc_fiche.dart';

// Onglet « Rendez-vous » d'une affaire, à toutes les étapes comme sur le site web :
// ses rendez-vous (visibles de tout membre du projet, même non invité), filtrés par
// période, et la prise de rendez-vous sur les créneaux du référent en priorité.
class OngletRendezVous extends ConsumerStatefulWidget {
  const OngletRendezVous({
    super.key,
    required this.affaire,
    required this.peutReserver,
    required this.peutOuvrir,
  });

  final AffairePipeline affaire;
  final bool peutReserver;
  final bool peutOuvrir;

  @override
  ConsumerState<OngletRendezVous> createState() => _OngletRendezVousState();
}

class _OngletRendezVousState extends ConsumerState<OngletRendezVous> {
  PeriodeRendezVous _periode = PeriodeRendezVous.aVenir;

  @override
  Widget build(BuildContext context) {
    final rendezVous = ref.watch(rendezVousProjetProvider(widget.affaire.id));

    return AffichageAsynchrone(
      valeur: rendezVous,
      surReessai: () => ref.invalidate(rendezVousProjetProvider(widget.affaire.id)),
      contenu: (liste) {
        final affiches = liste.where((r) => correspondALaPeriode(r, _periode)).toList()
          ..sort((a, b) => b.debut.compareTo(a.debut));

        return ListeOnglet(
          surRechargement: () => ref.refresh(rendezVousProjetProvider(widget.affaire.id).future),
          enfants: [
            if (widget.peutReserver)
              FilledButton.icon(
                onPressed: () => context.push(
                  Routes.versPrendreRendezVous(
                    idProjet: widget.affaire.id,
                    idReferent: widget.affaire.idReferent,
                  ),
                ),
                icon: const Icon(Icons.event_available_rounded),
                label: const Text('Prendre un rendez-vous'),
                style: FilledButton.styleFrom(
                  backgroundColor: CouleursCnx.primaire,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final periode in PeriodeRendezVous.values)
                    ElementDefilant(
                      constructeur: (reveler) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(periode.libelle),
                          selected: periode == _periode,
                          showCheckmark: false,
                          onSelected: (_) {
                            reveler();
                            setState(() => _periode = periode);
                          },
                          labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: periode == _periode ? Colors.white : CouleursCnx.texte,
                          ),
                          selectedColor: CouleursCnx.texte,
                          backgroundColor: CouleursCnx.surface,
                          side: BorderSide(
                            color: periode == _periode ? CouleursCnx.texte : CouleursCnx.bordure,
                          ),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (affiches.isEmpty)
              AffichageVide(
                icone: Icons.event_outlined,
                titre: 'Aucun rendez-vous',
                texte: _periode == PeriodeRendezVous.tout
                    ? "Aucun rendez-vous lié à cette affaire pour l'instant."
                    : 'Aucun rendez-vous sur cette période.',
              )
            else
              for (final r in affiches)
                CarteRendezVous(
                  rendezVous: r,
                  surAppui: widget.peutOuvrir
                      ? () => context.push(Routes.versDetailRendezVous(r.id))
                      : null,
                ),
          ],
        );
      },
    );
  }
}
