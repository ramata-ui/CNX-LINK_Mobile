import 'package:flutter/material.dart';

import '../../noyau/format/format_cnx.dart';
import '../../noyau/theme/couleurs.dart';

// Calendrier du mois (maquette « Rendez-vous ») : lettres des jours, jours du mois
// en cours et débordements grisés, jour choisi en rond vert, point sous les jours
// qui ont au moins un rendez-vous. Les flèches changent de mois.
class CalendrierRendezVous extends StatelessWidget {
  const CalendrierRendezVous({
    super.key,
    required this.mois,
    required this.jourChoisi,
    required this.joursOccupes,
    required this.surMois,
    required this.surJour,
  });

  // Premier jour du mois affiché.
  final DateTime mois;
  final DateTime jourChoisi;
  final Set<DateTime> joursOccupes;
  final ValueChanged<DateTime> surMois;
  final ValueChanged<DateTime> surJour;

  static const _lettres = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    // La grille commence le lundi de la semaine du 1er.
    final debutGrille = mois.subtract(Duration(days: mois.weekday - 1));
    final finMois = DateTime(mois.year, mois.month + 1, 0);
    final nombreCases = ((finMois.difference(debutGrille).inDays + 1) / 7).ceil() * 7;
    final aujourdhui = DateUtils.dateOnly(DateTime.now());

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDEFF2)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  FormatCnx.moisAnnee(mois),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Mois précédent',
                onPressed: () => surMois(DateTime(mois.year, mois.month - 1)),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              IconButton(
                tooltip: 'Mois suivant',
                onPressed: () => surMois(DateTime(mois.year, mois.month + 1)),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.1,
            children: [
              for (final lettre in _lettres)
                Center(
                  child: Text(
                    lettre,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: CouleursCnx.texteSecondaire,
                    ),
                  ),
                ),
              for (var i = 0; i < nombreCases; i++)
                _case(
                  DateTime(debutGrille.year, debutGrille.month, debutGrille.day + i),
                  aujourdhui,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _case(DateTime jour, DateTime aujourdhui) {
    final duMois = jour.month == mois.month;
    final choisi = DateUtils.isSameDay(jour, jourChoisi);
    final estAujourdhui = DateUtils.isSameDay(jour, aujourdhui);
    final occupe = joursOccupes.contains(jour);

    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => surJour(jour),
      child: Center(
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: choisi ? CouleursCnx.primaire : null,
            border: estAujourdhui && !choisi ? Border.all(color: CouleursCnx.primaireVif) : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                '${jour.day}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: choisi || estAujourdhui ? FontWeight.w700 : FontWeight.w400,
                  color: choisi
                      ? Colors.white
                      : duMois
                      ? CouleursCnx.texteCorps
                      : CouleursCnx.texteSecondaire.withValues(alpha: 0.6),
                ),
              ),
              if (occupe)
                Positioned(
                  bottom: 4,
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: choisi ? Colors.white : CouleursCnx.primaireVif,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
