import 'package:flutter/material.dart';

import '../../noyau/theme/couleurs.dart';

// Bande des 7 jours de la semaine du jour choisi, en pilules : le jour choisi
// plus grand en vert, un point sous les jours qui ont un rendez-vous.
class BandeJours extends StatelessWidget {
  const BandeJours({
    super.key,
    required this.jourChoisi,
    required this.joursOccupes,
    required this.surJour,
  });

  final DateTime jourChoisi;
  final Set<DateTime> joursOccupes;
  final ValueChanged<DateTime> surJour;

  static const _lettres = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final lundi = jourChoisi.subtract(Duration(days: jourChoisi.weekday - 1));
    return SizedBox(
      height: 82,
      child: Row(
        spacing: 6,
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: _PiluleJour(
                lettre: _lettres[i],
                jour: DateTime(lundi.year, lundi.month, lundi.day + i),
                jourChoisi: jourChoisi,
                joursOccupes: joursOccupes,
                surJour: surJour,
              ),
            ),
        ],
      ),
    );
  }
}

class _PiluleJour extends StatelessWidget {
  const _PiluleJour({
    required this.lettre,
    required this.jour,
    required this.jourChoisi,
    required this.joursOccupes,
    required this.surJour,
  });

  final String lettre;
  final DateTime jour;
  final DateTime jourChoisi;
  final Set<DateTime> joursOccupes;
  final ValueChanged<DateTime> surJour;

  @override
  Widget build(BuildContext context) {
    final choisi = DateUtils.isSameDay(jour, jourChoisi);
    final occupe = joursOccupes.contains(jour);
    final aujourdhui = DateUtils.isSameDay(jour, DateTime.now());
    return Semantics(
      button: true,
      selected: choisi,
      label: '${jour.day}${occupe ? ', avec rendez-vous' : ''}',
      excludeSemantics: true,
      child: Center(
        child: Material(
          color: choisi ? CouleursCnx.primaire : const Color(0xFFF1F5F3),
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => surJour(jour),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              height: choisi ? 80 : 70,
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    lettre,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: choisi ? Colors.white70 : CouleursCnx.texteSecondaire,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${jour.day}',
                    style: TextStyle(
                      fontSize: choisi ? 18 : 16,
                      fontWeight: choisi || aujourdhui ? FontWeight.w700 : FontWeight.w500,
                      color: choisi
                          ? Colors.white
                          : aujourdhui
                          ? CouleursCnx.primaire
                          : CouleursCnx.texte,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: !occupe
                          ? Colors.transparent
                          : choisi
                          ? Colors.white
                          : CouleursCnx.primaire,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
