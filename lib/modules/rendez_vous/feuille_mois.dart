import 'package:flutter/material.dart';

import '../../noyau/theme/couleurs.dart';
import 'calendrier_rendez_vous.dart';

// « Voir le mois » : panneau qui monte du bas avec le calendrier du mois entier.
// Toucher un jour ferme le panneau et renvoie ce jour ; « Revenir à aujourd'hui »
// renvoie la date du jour. Fermer sans choisir renvoie null.
Future<DateTime?> ouvrirCalendrierMois(
  BuildContext context, {
  required DateTime jourChoisi,
  required Set<DateTime> joursOccupes,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: CouleursCnx.surface,
    builder: (_) => _FeuilleMois(jourChoisi: jourChoisi, joursOccupes: joursOccupes),
  );
}

class _FeuilleMois extends StatefulWidget {
  const _FeuilleMois({required this.jourChoisi, required this.joursOccupes});

  final DateTime jourChoisi;
  final Set<DateTime> joursOccupes;

  @override
  State<_FeuilleMois> createState() => _FeuilleMoisState();
}

class _FeuilleMoisState extends State<_FeuilleMois> {
  late DateTime _mois = DateTime(widget.jourChoisi.year, widget.jourChoisi.month);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CalendrierRendezVous(
              mois: _mois,
              jourChoisi: widget.jourChoisi,
              joursOccupes: widget.joursOccupes,
              surMois: (mois) => setState(() => _mois = mois),
              surJour: (jour) => Navigator.pop(context, jour),
            ),
            const SizedBox(height: 12),
            const _Legende(),
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, DateUtils.dateOnly(DateTime.now())),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFF1F5F3),
                  foregroundColor: CouleursCnx.texte,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                child: const Text('Revenir à aujourd’hui'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Legende extends StatelessWidget {
  const _Legende();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire);
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(color: CouleursCnx.primaireVif, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        const Text('Jour avec rendez-vous', style: style),
        const SizedBox(width: 16),
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: CouleursCnx.primaireVif, width: 1.5),
          ),
        ),
        const SizedBox(width: 6),
        const Text('Aujourd’hui', style: style),
      ],
    );
  }
}
