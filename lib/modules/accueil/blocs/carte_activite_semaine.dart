import 'package:flutter/material.dart';

import '../calculs_tableau_de_bord.dart';

// Grande carte verte en haut du tableau de bord : nombre réel d'éléments créés
// ces 7 derniers jours (requêtes, documents, annonces, projets) et sa petite
// courbe jour par jour.
class CarteActiviteSemaine extends StatelessWidget {
  const CarteActiviteSemaine({super.key, required this.dates});

  final List<DateTime?> dates;

  static const _vert = Color(0xFF1D7852);

  @override
  Widget build(BuildContext context) {
    final points = courbeActivite(dates, jours: 7, maintenant: DateTime.now());
    final valeurs = [for (final point in points) point.valeur];
    final total = valeurs.fold<int>(0, (somme, valeur) => somme + valeur);

    return Container(
      height: 178,
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
      decoration: BoxDecoration(color: _vert, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'Activité de la semaine',
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
              ),
              _PictoCourbe(),
            ],
          ),
          const Spacer(),
          // Le chiffre et sa phrase à gauche, la mini-courbe à droite : jamais l'un sur l'autre.
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$total',
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w600,
                        height: 1,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'élément${total > 1 ? 's' : ''} ces 7 derniers jours',
                      style: const TextStyle(fontSize: 13.5, color: Color(0xE0FFFFFF)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ExcludeSemantics(
                child: CustomPaint(size: const Size(110, 64), painter: _MiniCourbe(valeurs)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PictoCourbe extends StatelessWidget {
  const _PictoCourbe();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: const BoxDecoration(color: Color(0x2EFFFFFF), shape: BoxShape.circle),
      child: const Icon(Icons.show_chart_rounded, size: 18, color: Colors.white),
    );
  }
}

// Une barre pâle par jour et la courbe blanche qui relie les sommets.
class _MiniCourbe extends CustomPainter {
  _MiniCourbe(this.valeurs);

  final List<int> valeurs;

  @override
  void paint(Canvas canvas, Size taille) {
    if (valeurs.isEmpty) return;
    final maximum = valeurs.fold<int>(1, (m, v) => v > m ? v : m);
    final pas = valeurs.length > 1 ? taille.width / (valeurs.length - 1) : 0.0;
    double hauteurDe(int v) => taille.height - 8 - (v / maximum) * (taille.height - 16);
    final points = [
      for (var i = 0; i < valeurs.length; i++) Offset(i * pas, hauteurDe(valeurs[i])),
    ];

    final barre = Paint()..color = const Color(0x47FFFFFF);
    for (final point in points) {
      final rect = Rect.fromLTRB(point.dx - 3, point.dy, point.dx + 3, taille.height);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)), barre);
    }

    final courbe = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      final milieu = (a.dx + b.dx) / 2;
      courbe.cubicTo(milieu, a.dy, milieu, b.dy, b.dx, b.dy);
    }
    canvas.drawPath(
      courbe,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_MiniCourbe ancien) => ancien.valeurs != valeurs;
}
