import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'carte_rendez_vous.dart';
import 'depot_rendez_vous.dart';
import 'modeles_rendez_vous.dart';
import 'regles_rendez_vous.dart';

// Mes rendez-vous (onglet de la barre du bas) : les rendez-vous que le compte
// organise, a créés ou auxquels il est invité, filtrés par période (« À venir »
// par défaut, comme sur le site web) et par statut. Le bouton « + » demande un
// rendez-vous sur un créneau, avec le droit correspondant.
class EcranRendezVous extends ConsumerStatefulWidget {
  const EcranRendezVous({super.key});

  @override
  ConsumerState<EcranRendezVous> createState() => _EcranRendezVousState();
}

class _EcranRendezVousState extends ConsumerState<EcranRendezVous> {
  PeriodeRendezVous _periode = PeriodeRendezVous.aVenir;
  String? _statut;

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final rendezVous = ref.watch(rendezVousProvider);
    final droits = utilisateur == null ? null : DroitsRendezVous.de(utilisateur);

    return Stack(
      children: [
        Column(
          children: [
            const Entete(titre: 'Mes rendez-vous'),
            Expanded(
              child: utilisateur == null
                  ? const AffichageChargement()
                  : AffichageAsynchrone(
                      valeur: rendezVous,
                      surReessai: () => ref.invalidate(rendezVousProvider),
                      contenu: (liste) => _contenu(liste, utilisateur, droits!),
                    ),
            ),
          ],
        ),
        if (droits?.demander ?? false)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton(
              heroTag: 'prendre-rendez-vous',
              onPressed: () => context.push(Routes.prendreRendezVous),
              tooltip: 'Prendre un rendez-vous',
              backgroundColor: CouleursCnx.primaire,
              foregroundColor: Colors.white,
              shape: const CircleBorder(),
              child: const Icon(Icons.add_rounded, size: 28),
            ),
          ),
      ],
    );
  }

  Widget _contenu(List<RendezVous> liste, Utilisateur utilisateur, DroitsRendezVous droits) {
    final miens = liste.where((r) => estVisiblePour(r, utilisateur.id)).toList();
    final affiches = miens
        .where((r) => correspondALaPeriode(r, _periode))
        .where((r) => _statut == null || r.statut == _statut)
        .toList();
    // Les rendez-vous passés, du plus récent au plus ancien.
    if (_periode == PeriodeRendezVous.passes) affiches.sort((a, b) => b.debut.compareTo(a.debut));
    final aRejoindre = miens.where((r) => estJoignable(r)).firstOrNull;

    return RefreshIndicator(
      color: CouleursCnx.primaire,
      onRefresh: () => ref.refresh(rendezVousProvider.future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          if (aRejoindre != null && droits.rejoindre) ...[BandeauRejoindre(rendezVous: aRejoindre), const SizedBox(height: 12)],
          _Pastilles<PeriodeRendezVous>(
            valeur: _periode,
            options: [for (final p in PeriodeRendezVous.values) (valeur: p, libelle: p.libelle)],
            surChoix: (p) => setState(() => _periode = p!),
          ),
          const SizedBox(height: 8),
          _Pastilles<String?>(
            valeur: _statut,
            options: [
              (valeur: null, libelle: 'Tous les statuts'),
              for (final s in const ['pending', 'confirmed', 'cancelled', 'completed']) (valeur: s, libelle: libelleStatutRendezVous(s)),
            ],
            surChoix: (s) => setState(() => _statut = s),
          ),
          const SizedBox(height: 12),
          if (affiches.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: AffichageVide(
                icone: Icons.event_outlined,
                titre: 'Aucun rendez-vous',
                texte: droits.demander
                    ? 'Prenez rendez-vous avec notre équipe quand vous le souhaitez.'
                    : 'Les demandes de rendez-vous sont faites par les managers de votre entreprise.',
              ),
            )
          else
            for (final r in affiches) ...[
              CarteRendezVous(
                rendezVous: r,
                surAppui: droits.ouvrirDetail ? () => context.push(Routes.versDetailRendezVous(r.id)) : null,
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _Pastilles<T> extends StatelessWidget {
  const _Pastilles({required this.valeur, required this.options, required this.surChoix});

  final T valeur;
  final List<({T valeur, String libelle})> options;
  final ValueChanged<T?> surChoix;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final option in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(option.libelle),
                selected: option.valeur == valeur,
                showCheckmark: false,
                onSelected: (_) => surChoix(option.valeur),
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: option.valeur == valeur ? Colors.white : CouleursCnx.texte,
                ),
                selectedColor: CouleursCnx.texte,
                backgroundColor: CouleursCnx.surface,
                side: BorderSide(color: option.valeur == valeur ? CouleursCnx.texte : CouleursCnx.bordure),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
        ],
      ),
    );
  }
}
