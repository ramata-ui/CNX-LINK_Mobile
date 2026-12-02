import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/etats_affichage.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_rendez_vous.dart';
import 'modeles_rendez_vous.dart';
import 'pastille_choix.dart';
import 'regles_rendez_vous.dart';

// Créneaux réservables par fenêtres de deux semaines : « Créneau » et la période
// avec ses flèches, les jours qui ont des créneaux en pilules, puis les horaires
// du jour choisi en pastilles.
class SelecteurCreneau extends ConsumerStatefulWidget {
  const SelecteurCreneau({
    super.key,
    required this.idOrganisateur,
    required this.debutFenetre,
    required this.nombreJours,
    required this.selection,
    required this.surFenetre,
    required this.surChoix,
  });

  final int? idOrganisateur;
  final DateTime debutFenetre;
  final int nombreJours;
  final InstanceCreneau? selection;
  final ValueChanged<DateTime> surFenetre;
  final ValueChanged<InstanceCreneau> surChoix;

  @override
  ConsumerState<SelecteurCreneau> createState() => _SelecteurCreneauState();
}

class _SelecteurCreneauState extends ConsumerState<SelecteurCreneau> {
  late Future<Resultat<List<InstanceCreneau>>> _chargement = _charger();
  DateTime? _jourChoisi;

  Future<Resultat<List<InstanceCreneau>>> _charger() => ref
      .read(depotRendezVousProvider)
      .creneaux(
        widget.debutFenetre,
        widget.debutFenetre.add(Duration(days: widget.nombreJours)),
        idOrganisateur: widget.idOrganisateur,
      );

  @override
  void didUpdateWidget(covariant SelecteurCreneau ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.debutFenetre != widget.debutFenetre) {
      _chargement = _charger();
      _jourChoisi = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final mesRendezVous = ref.watch(rendezVousProvider).value ?? const <RendezVous>[];
    final exclus = utilisateur == null
        ? <DateTime>{}
        : debutsReserves(mesRendezVous, utilisateur.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _EnteteFenetre(
          debut: widget.debutFenetre,
          nombreJours: widget.nombreJours,
          surFenetre: widget.surFenetre,
        ),
        const SizedBox(height: 10),
        FutureBuilder(
          future: _chargement,
          builder: (context, instantane) {
            if (!instantane.hasData) return const SizedBox(height: 140, child: Squelette());
            // Un échec revient à ne proposer aucun créneau, comme sur le site web.
            final instances = switch (instantane.data!) {
              Succes(:final donnee) => donnee,
              Echec() => const <InstanceCreneau>[],
            };
            final jours = creneauxParJour(instances, debutsExclus: exclus);
            if (jours.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Aucun créneau disponible sur cette période.',
                  style: TextStyle(fontSize: 13.5, color: CouleursCnx.texteSecondaire),
                ),
              );
            }
            final jour = _jourChoisi != null && jours.containsKey(_jourChoisi)
                ? _jourChoisi!
                : jours.keys.first;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _JoursDisponibles(
                  jours: jours.keys.toList(),
                  jourChoisi: jour,
                  surJour: (j) => setState(() => _jourChoisi = j),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final creneau in jours[jour]!)
                      PastilleChoix(
                        libelle: FormatCnx.heure(creneau.debut),
                        choisie:
                            widget.selection?.debut == creneau.debut &&
                            widget.selection?.idCreneau == creneau.idCreneau,
                        surAppui: () => widget.surChoix(creneau),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

// « Créneau », puis « 1 – 14 déc. » entre deux flèches rondes.
class _EnteteFenetre extends StatelessWidget {
  const _EnteteFenetre({required this.debut, required this.nombreJours, required this.surFenetre});

  final DateTime debut;
  final int nombreJours;
  final ValueChanged<DateTime> surFenetre;

  @override
  Widget build(BuildContext context) {
    final fin = debut.add(Duration(days: nombreJours - 1));
    final peutReculer = debut.isAfter(DateUtils.dateOnly(DateTime.now()));
    Widget fleche(IconData icone, String libelle, VoidCallback? surAppui) => IconButton(
      tooltip: libelle,
      onPressed: surAppui,
      style: IconButton.styleFrom(
        backgroundColor: const Color(0xFFF1F5F3),
        fixedSize: const Size(36, 36),
        minimumSize: const Size(36, 36),
      ),
      icon: Icon(icone, size: 18, color: CouleursCnx.texte),
    );

    return Row(
      children: [
        const Expanded(
          child: Text('Créneau', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        ),
        fleche(
          Icons.chevron_left_rounded,
          'Deux semaines plus tôt',
          peutReculer ? () => surFenetre(debut.subtract(Duration(days: nombreJours))) : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            '${FormatCnx.jourMois(debut)} – ${FormatCnx.jourMois(fin)}',
            style: const TextStyle(fontSize: 13.5, color: CouleursCnx.texteSecondaire),
          ),
        ),
        fleche(
          Icons.chevron_right_rounded,
          'Deux semaines plus tard',
          () => surFenetre(debut.add(Duration(days: nombreJours))),
        ),
      ],
    );
  }
}

// Jours qui ont au moins un créneau libre, en pilules qui défilent.
class _JoursDisponibles extends StatelessWidget {
  const _JoursDisponibles({required this.jours, required this.jourChoisi, required this.surJour});

  final List<DateTime> jours;
  final DateTime jourChoisi;
  final ValueChanged<DateTime> surJour;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 70,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: jours.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final jour = jours[i];
          final choisi = DateUtils.isSameDay(jour, jourChoisi);
          final lettre = FormatCnx.jourSemaine(jour);
          return Semantics(
            button: true,
            selected: choisi,
            child: Material(
              color: choisi ? CouleursCnx.primaire : const Color(0xFFF1F5F3),
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => surJour(jour),
                child: SizedBox(
                  width: 56,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        lettre.isEmpty ? '' : lettre[0].toUpperCase() + lettre.substring(1),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: choisi ? Colors.white70 : CouleursCnx.texteSecondaire,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${jour.day}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: choisi ? Colors.white : CouleursCnx.texte,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
