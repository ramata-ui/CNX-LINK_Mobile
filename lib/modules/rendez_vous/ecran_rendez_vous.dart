import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../visite_guidee/cible_visite.dart';
import 'bande_jours.dart';
import 'carte_google_agenda.dart';
import 'carte_rendez_vous.dart';
import 'cartes_liste_rendez_vous.dart';
import 'depot_rendez_vous.dart';
import 'feuille_mois.dart';
import 'modeles_rendez_vous.dart';
import 'regles_rendez_vous.dart';

// Mes rendez-vous : bandeau « Rejoindre » pendant une visio, date du jour et
// « Voir le mois », bande des jours de la semaine, rendez-vous du jour choisi,
// « À venir » en grandes cartes puis « Historique ». Le bouton « + » demande un
// rendez-vous, avec le droit correspondant.
class EcranRendezVous extends ConsumerStatefulWidget {
  const EcranRendezVous({super.key});

  @override
  ConsumerState<EcranRendezVous> createState() => _EcranRendezVousState();
}

class _EcranRendezVousState extends ConsumerState<EcranRendezVous> {
  // Au-delà, « Voir tout » déplie la liste.
  static const _nombreReduit = 3;

  DateTime _jourChoisi = DateUtils.dateOnly(DateTime.now());
  bool _toutAVenir = false;

  Future<void> _voirLeMois(Set<DateTime> joursOccupes) async {
    final jour = await ouvrirCalendrierMois(
      context,
      jourChoisi: _jourChoisi,
      joursOccupes: joursOccupes,
    );
    if (jour != null && mounted) setState(() => _jourChoisi = jour);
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
    // Historique comme sur le site web : passés, ou terminés avant leur heure de fin.
    final passes = visibles.where((r) => estDansHistorique(r)).toList()
      ..sort((a, b) => b.debut.compareTo(a.debut));
    final aVenir = visibles.where((r) => !estDansHistorique(r)).toList()
      ..sort((a, b) => a.debut.compareTo(b.debut));
    final duJour = visibles.where((r) => DateUtils.isSameDay(r.debut, _jourChoisi)).toList()
      ..sort((a, b) => a.debut.compareTo(b.debut));
    final joursOccupes = {for (final r in visibles) DateUtils.dateOnly(r.debut)};
    final aRejoindre = visibles.where((r) => estJoignable(r)).firstOrNull;
    VoidCallback? ouvrir(RendezVous r) =>
        droits.ouvrirDetail ? () => context.push(Routes.versDetailRendezVous(r.id)) : null;

    return ColoredBox(
      color: CouleursCnx.surface,
      child: RefreshIndicator(
        color: CouleursCnx.primaire,
        onRefresh: () => ref.refresh(rendezVousProvider.future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            if (aRejoindre != null && droits.rejoindre) ...[
              const SizedBox(height: 8),
              BandeauRejoindre(rendezVous: aRejoindre),
            ],
            // Comme le site : seulement avec le droit de synchroniser l'agenda.
            if (utilisateur.peut('client.appointments.calendar-sync')) ...[
              const SizedBox(height: 10),
              CibleVisite(
                nom: 'agenda-google',
                child: CarteGoogleAgenda(idUtilisateur: utilisateur.id),
              ),
              const SizedBox(height: 6),
            ],
            _LigneAujourdhui(surVoirLeMois: () => _voirLeMois(joursOccupes)),
            const SizedBox(height: 8),
            CibleVisite(
              nom: 'jours-rendez-vous',
              child: BandeJours(
                jourChoisi: _jourChoisi,
                joursOccupes: joursOccupes,
                surJour: (jour) => setState(() => _jourChoisi = jour),
              ),
            ),
            const SizedBox(height: 20),
            _TitreSection(
              titre: FormatCnx.jourSansAnnee(_jourChoisi),
              action: droits.demander
                  ? _Lien('Ajouter', () => context.push(Routes.prendreRendezVous))
                  : null,
            ),
            if (duJour.isEmpty)
              const _TexteVide('Aucun rendez-vous ce jour-là.')
            else
              for (final r in duJour) LigneRendezVous(rendezVous: r, surAppui: ouvrir(r)),
            const SizedBox(height: 22),
            _TitreSection(
              titre: 'À venir',
              nombre: aVenir.length,
              action: aVenir.length > _nombreReduit
                  ? _Lien(
                      _toutAVenir ? 'Réduire' : 'Voir tout',
                      () => setState(() => _toutAVenir = !_toutAVenir),
                    )
                  : null,
            ),
            if (aVenir.isEmpty)
              _TexteVide(
                droits.demander
                    ? 'Aucun rendez-vous à venir. Prenez rendez-vous avec notre équipe avec « + ».'
                    : 'Aucun rendez-vous à venir.',
              )
            else
              for (final r in aVenir.take(_toutAVenir ? aVenir.length : _nombreReduit))
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: CarteAVenir(
                    rendezVous: r,
                    peutOuvrir: droits.ouvrirDetail,
                    peutRejoindre: droits.rejoindre,
                  ),
                ),
            // Seulement si le compte a des rendez-vous passés ; « Voir tout » ouvre
            // l'historique complet (recherche, statut, mois), comme le site web.
            if (passes.isNotEmpty) ...[
              const SizedBox(height: 22),
              _TitreSection(
                titre: 'Historique',
                action: _Lien(
                  'Voir tout (${passes.length})',
                  () => context.push(Routes.historiqueRendezVous),
                ),
              ),
              _CadreHistorique(
                lignes: [
                  for (final r in passes.take(_nombreReduit))
                    LigneRendezVous(rendezVous: r, surAppui: ouvrir(r)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// « Aujourd'hui, lundi 1 décembre » et le lien « Voir le mois ».
class _LigneAujourdhui extends StatelessWidget {
  const _LigneAujourdhui({required this.surVoirLeMois});

  final VoidCallback surVoirLeMois;

  @override
  Widget build(BuildContext context) {
    final jour = FormatCnx.jourSansAnnee(DateTime.now());
    return Row(
      children: [
        Expanded(
          child: Text(
            'Aujourd’hui, ${jour[0].toLowerCase()}${jour.substring(1)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, color: CouleursCnx.texteSecondaire),
          ),
        ),
        TextButton.icon(
          onPressed: surVoirLeMois,
          style: TextButton.styleFrom(
            foregroundColor: CouleursCnx.primaire,
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          icon: const Icon(Icons.calendar_month_outlined, size: 19),
          label: const Text(
            'Voir le mois',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

// Titre de partie, avec son nombre en pastille verte et un lien à droite.
class _TitreSection extends StatelessWidget {
  const _TitreSection({required this.titre, this.nombre, this.action});

  final String titre;
  final int? nombre;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          Flexible(
            child: Text(
              titre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          if (nombre != null && nombre! > 0) ...[
            const SizedBox(width: 8),
            Container(
              constraints: const BoxConstraints(minWidth: 24),
              height: 24,
              padding: const EdgeInsets.symmetric(horizontal: 7),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: CouleursCnx.primaire,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$nombre',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
          const Spacer(),
          ?action,
        ],
      ),
    );
  }
}

class _Lien extends StatelessWidget {
  const _Lien(this.libelle, this.surAppui);

  final String libelle;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: surAppui,
      style: TextButton.styleFrom(
        foregroundColor: CouleursCnx.primaire,
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
      child: Text(libelle, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
    );
  }
}

class _TexteVide extends StatelessWidget {
  const _TexteVide(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        texte,
        style: const TextStyle(fontSize: 13.5, color: CouleursCnx.texteSecondaire),
      ),
    );
  }
}

// Cadre gris-vert clair de l'historique, lignes séparées par un trait fin.
class _CadreHistorique extends StatelessWidget {
  const _CadreHistorique({required this.lignes});

  final List<Widget> lignes;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F6F4),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE8EDEA)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < lignes.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Color(0xFFE8EDEA)),
            lignes[i],
          ],
        ],
      ),
    );
  }
}
