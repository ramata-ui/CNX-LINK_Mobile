import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../visite_guidee/cible_visite.dart';
import 'calendrier_rendez_vous.dart';
import 'carte_rendez_vous.dart';
import 'depot_rendez_vous.dart';
import 'modeles_rendez_vous.dart';
import 'regles_rendez_vous.dart';

// Mes rendez-vous (maquette « Rendez-vous ») : pastilles de période et de statut,
// calendrier du mois avec un point sur les jours occupés, carte du jour choisi
// avec « Ajouter », puis la liste de la période (« À venir » par défaut, comme sur
// le site web). Le bouton « + » demande un rendez-vous, avec le droit correspondant.
class EcranRendezVous extends ConsumerStatefulWidget {
  const EcranRendezVous({super.key});

  @override
  ConsumerState<EcranRendezVous> createState() => _EcranRendezVousState();
}

class _EcranRendezVousState extends ConsumerState<EcranRendezVous> {
  PeriodeRendezVous _periode = PeriodeRendezVous.aVenir;
  String? _statut;
  DateTime _jourChoisi = DateUtils.dateOnly(DateTime.now());
  DateTime _mois = DateTime(DateTime.now().year, DateTime.now().month);

  bool get _estModifie {
    final aujourdhui = DateUtils.dateOnly(DateTime.now());
    return _periode != PeriodeRendezVous.aVenir ||
        _statut != null ||
        !DateUtils.isSameDay(_jourChoisi, aujourdhui) ||
        _mois != DateTime(aujourdhui.year, aujourdhui.month);
  }

  void _reinitialiser() {
    final aujourdhui = DateUtils.dateOnly(DateTime.now());
    setState(() {
      _periode = PeriodeRendezVous.aVenir;
      _statut = null;
      _jourChoisi = aujourdhui;
      _mois = DateTime(aujourdhui.year, aujourdhui.month);
    });
  }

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
            child: CibleVisite(
              nom: 'actions-page',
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
          ),
      ],
    );
  }

  Widget _contenu(List<RendezVous> liste, Utilisateur utilisateur, DroitsRendezVous droits) {
    final visibles = liste.where((r) => estVisiblePour(r, utilisateur.id)).toList();
    final miens = visibles.where((r) => _statut == null || r.statut == _statut).toList();
    final affiches = miens.where((r) => correspondALaPeriode(r, _periode)).toList();
    // Les rendez-vous passés, du plus récent au plus ancien.
    if (_periode == PeriodeRendezVous.passes) affiches.sort((a, b) => b.debut.compareTo(a.debut));
    final aRejoindre = visibles.where((r) => estJoignable(r)).firstOrNull;
    final duJour = miens.where((r) => DateUtils.isSameDay(r.debut, _jourChoisi)).toList()
      ..sort((a, b) => a.debut.compareTo(b.debut));

    Widget carte(RendezVous r) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: CarteRendezVous(
        rendezVous: r,
        surAppui: droits.ouvrirDetail
            ? () => context.push(Routes.versDetailRendezVous(r.id))
            : null,
      ),
    );

    return RefreshIndicator(
      color: CouleursCnx.primaire,
      onRefresh: () => ref.refresh(rendezVousProvider.future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          if (aRejoindre != null && droits.rejoindre) ...[
            BandeauRejoindre(rendezVous: aRejoindre),
            const SizedBox(height: 12),
          ],
          // Deux filtres nommés, comme les menus « Période » et « Statut » du site web sur mobile.
          CibleVisite(
            nom: 'filtres-rendez-vous',
            child: Row(
              children: [
                Expanded(
                  child: _Filtre<PeriodeRendezVous>(
                    titre: 'Période',
                    valeur: _periode,
                    sansChoix: _periode == PeriodeRendezVous.tout,
                    options: {for (final p in PeriodeRendezVous.values) p: p.libelle},
                    surChoix: (p) => setState(() => _periode = p),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Filtre<String>(
                    titre: 'Statut',
                    valeur: _statut ?? _tousStatuts,
                    actif: _statut != null,
                    sansChoix: _statut == null,
                    options: {
                      _tousStatuts: 'Tous les statuts',
                      for (final s in const ['pending', 'confirmed', 'cancelled', 'completed'])
                        s: libelleStatutRendezVous(s),
                    },
                    surChoix: (s) => setState(() => _statut = s == _tousStatuts ? null : s),
                  ),
                ),
                const SizedBox(width: 8),
                // Remet la période « À venir », tous les statuts et le calendrier sur aujourd'hui.
                IconButton(
                  tooltip: 'Réinitialiser les filtres',
                  onPressed: _estModifie ? _reinitialiser : null,
                  style: IconButton.styleFrom(
                    backgroundColor: _estModifie ? CouleursCnx.primaireClair : CouleursCnx.surface,
                    foregroundColor: CouleursCnx.primaire,
                    disabledForegroundColor: const Color(0xFFB4BCC8),
                    fixedSize: const Size(48, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: _estModifie ? CouleursCnx.primaireVif : const Color(0xFFE2E5E9),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.restart_alt_rounded, size: 22),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CalendrierRendezVous(
            mois: _mois,
            jourChoisi: _jourChoisi,
            joursOccupes: {for (final r in miens) DateUtils.dateOnly(r.debut)},
            surMois: (mois) => setState(() => _mois = mois),
            surJour: (jour) => setState(() {
              _jourChoisi = jour;
              _mois = DateTime(jour.year, jour.month);
            }),
          ),
          const SizedBox(height: 12),
          _CarteJour(
            jour: _jourChoisi,
            peutAjouter: droits.demander,
            rendezVous: [for (final r in duJour) carte(r)],
          ),
          const SizedBox(height: 22),
          Text(
            '${_periode.libelle.toUpperCase()} · ${affiches.length}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: CouleursCnx.texteSecondaire,
            ),
          ),
          if (affiches.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: AffichageVide(
                icone: Icons.event_outlined,
                titre: 'Aucun rendez-vous',
                texte: droits.demander
                    ? 'Prenez rendez-vous avec notre équipe quand vous le souhaitez.'
                    : 'Les demandes de rendez-vous sont faites par les managers de votre entreprise.',
              ),
            )
          else
            for (final r in affiches) carte(r),
        ],
      ),
    );
  }
}

// Carte du jour choisi : « Samedi 31 octobre », lien « Ajouter », rendez-vous du jour.
class _CarteJour extends StatelessWidget {
  const _CarteJour({required this.jour, required this.peutAjouter, required this.rendezVous});

  final DateTime jour;
  final bool peutAjouter;
  final List<Widget> rendezVous;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDEFF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    FormatCnx.jourSansAnnee(jour),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
                if (peutAjouter)
                  TextButton(
                    onPressed: () => context.push(Routes.prendreRendezVous),
                    style: TextButton.styleFrom(foregroundColor: CouleursCnx.primaire),
                    child: const Text(
                      'Ajouter',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
          if (rendezVous.isEmpty)
            const Text(
              'Aucun rendez-vous ce jour-là.',
              style: TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
            )
          else
            ...rendezVous,
        ],
      ),
    );
  }
}

const _tousStatuts = 'tous';

// Sélecteur de filtre : nom du filtre au-dessus de la valeur choisie. Un appui
// ouvre la liste des choix en bas de l'écran, le choix actuel coché.
class _Filtre<T> extends StatelessWidget {
  const _Filtre({
    required this.titre,
    required this.valeur,
    required this.options,
    required this.surChoix,
    this.actif = false,
    this.sansChoix = false,
  });

  final String titre;
  final T valeur;
  final Map<T, String> options;
  final ValueChanged<T> surChoix;

  // Vrai quand le filtre réduit la liste (bordure verte).
  final bool actif;

  // Valeur « tout » (tous les statuts, toutes les dates) : seul le nom du filtre s'affiche.
  final bool sansChoix;

  Future<void> _ouvrir(BuildContext context) async {
    final choix = await showModalBottomSheet<T>(
      context: context,
      showDragHandle: true,
      backgroundColor: CouleursCnx.surface,
      builder: (contexte) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                titre,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: CouleursCnx.texte,
                ),
              ),
            ),
            for (final option in options.entries)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                title: Text(
                  option.value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: option.key == valeur ? FontWeight.w700 : FontWeight.w500,
                    color: option.key == valeur ? CouleursCnx.primaire : CouleursCnx.texte,
                  ),
                ),
                trailing: option.key == valeur
                    ? const Icon(Icons.check_rounded, color: CouleursCnx.primaire)
                    : null,
                onTap: () => Navigator.pop(contexte, option.key),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choix != null) surChoix(choix);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: actif ? CouleursCnx.primaireClair : CouleursCnx.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: actif ? CouleursCnx.primaireVif : const Color(0xFFE2E5E9)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _ouvrir(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: sansChoix
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Text(
                          titre,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: CouleursCnx.texte,
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titre,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: CouleursCnx.texteSecondaire,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            options[valeur] ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: actif ? CouleursCnx.primaire : CouleursCnx.texte,
                            ),
                          ),
                        ],
                      ),
              ),
              Icon(
                Icons.expand_more_rounded,
                color: actif ? CouleursCnx.primaire : CouleursCnx.texteSecondaire,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
