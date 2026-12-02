import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../noyau/theme/couleurs.dart';
import '../calculs_tableau_de_bord.dart';
import 'info_bulle_courbe.dart';
import 'section_tableau.dart';

// « Activité du réseau » : éléments créés par jour (requêtes, documents,
// annonces, projets) sur 7 ou 30 jours. Toucher la courbe affiche le détail d'un jour.
class GraphiqueActivite extends StatefulWidget {
  const GraphiqueActivite({super.key, required this.dates});

  final List<DateTime?> dates;

  @override
  State<GraphiqueActivite> createState() => _GraphiqueActiviteState();
}

class _GraphiqueActiviteState extends State<GraphiqueActivite> {
  bool _surSemaine = true;
  int? _pointChoisi;

  @override
  Widget build(BuildContext context) {
    final points = courbeActivite(
      widget.dates,
      jours: _surSemaine ? 7 : 30,
      maintenant: DateTime.now(),
    );
    final total = points.fold<int>(0, (somme, point) => somme + point.valeur);
    final choisi = points[(_pointChoisi ?? points.length - 1).clamp(0, points.length - 1)];
    final indexChoisi = points.indexOf(choisi);

    return CarteTableau(
      enfant: _contenu(points, total, choisi, indexChoisi),
    );
  }

  Widget _contenu(List<PointActivite> points, int total, PointActivite choisi, int indexChoisi) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: TitreSection('Activité du réseau')),
            _Bascule(
              surSemaine: _surSemaine,
              surChoix: (semaine) => setState(() {
                _surSemaine = semaine;
                _pointChoisi = null;
              }),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$total ',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: CouleursCnx.texte,
                ),
              ),
              TextSpan(
                text: _surSemaine ? 'éléments en 7 jours' : 'éléments en 30 jours',
                style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: _PeintreCourbe.hauteur,
          child: LayoutBuilder(
            builder: (context, contraintes) {
              final largeur = contraintes.maxWidth;
              final pas = points.length > 1 ? largeur / (points.length - 1) : 0.0;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => _choisir(details.localPosition.dx, largeur, points.length),
                onHorizontalDragUpdate: (details) =>
                    _choisir(details.localPosition.dx, largeur, points.length),
                child: Stack(
                  children: [
                    CustomPaint(
                      size: Size(largeur, _PeintreCourbe.hauteur),
                      painter: _PeintreCourbe(
                        valeurs: [for (final p in points) p.valeur],
                        indexChoisi: indexChoisi,
                      ),
                    ),
                    Positioned.fill(
                      child: InfoBulleCourbe(
                        x: indexChoisi * pas,
                        largeur: largeur,
                        valeur: '${choisi.valeur} élément${choisi.valeur > 1 ? 's' : ''}',
                        date: DateFormat('E d MMM', 'fr_FR').format(choisi.jour),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < points.length; i++)
              if (_surSemaine || i % 6 == 0 || i == points.length - 1)
                Text(
                  points[i].libelle,
                  style: const TextStyle(fontSize: 11, color: CouleursCnx.texteSecondaire),
                ),
          ],
        ),
      ],
    );
  }

  void _choisir(double x, double largeur, int nombre) {
    final index = (x / largeur * (nombre - 1)).round().clamp(0, nombre - 1);
    if (index != _pointChoisi) setState(() => _pointChoisi = index);
  }
}

class _Bascule extends StatelessWidget {
  const _Bascule({required this.surSemaine, required this.surChoix});

  final bool surSemaine;
  final ValueChanged<bool> surChoix;

  @override
  Widget build(BuildContext context) {
    Widget bouton(String libelle, bool actif, bool valeur) => Semantics(
      button: true,
      selected: actif,
      child: GestureDetector(
        onTap: () => surChoix(valeur),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: actif ? CouleursCnx.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: actif
                ? const [BoxShadow(color: Color(0x14111928), blurRadius: 4, offset: Offset(0, 1))]
                : null,
          ),
          child: Text(
            libelle,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: actif ? CouleursCnx.texte : CouleursCnx.texteSecondaire,
            ),
          ),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: CouleursCnx.fondBoutonRond,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          bouton('7 j', surSemaine, true),
          const SizedBox(width: 4),
          bouton('30 j', !surSemaine, false),
        ],
      ),
    );
  }
}

// Courbe lissée avec remplissage dégradé, ligne de base et repère sur le point choisi.
class _PeintreCourbe extends CustomPainter {
  _PeintreCourbe({required this.valeurs, required this.indexChoisi});

  final List<int> valeurs;
  final int indexChoisi;

  static const _vert = Color(0xFF099955);

  // Le haut est laissé libre pour l'infobulle ; les tirets partent sous sa pointe.
  static const hauteur = 168.0;
  static const _debutTirets = 48.0;
  static const _haut = 58.0;
  static const _bas = 160.0;

  @override
  void paint(Canvas canvas, Size taille) {
    final maximum = valeurs.fold<int>(0, (m, v) => v > m ? v : m);
    final echelle = maximum == 0 ? 1 : maximum;
    final pas = valeurs.length > 1 ? taille.width / (valeurs.length - 1) : 0.0;
    final points = [
      for (var i = 0; i < valeurs.length; i++)
        Offset(i * pas, _bas - (valeurs[i] / echelle) * (_bas - _haut)),
    ];

    canvas.drawLine(
      const Offset(0, _bas),
      Offset(taille.width, _bas),
      Paint()..color = const Color(0xFFEEF0F2),
    );

    final courbe = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      final milieu = (a.dx + b.dx) / 2;
      courbe.cubicTo(milieu, a.dy, milieu, b.dy, b.dx, b.dy);
    }

    final aire = Path.from(courbe)
      ..lineTo(points.last.dx, _bas)
      ..lineTo(points.first.dx, _bas)
      ..close();
    canvas.drawPath(
      aire,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_vert.withValues(alpha: 0.28), _vert.withValues(alpha: 0)],
        ).createShader(Rect.fromLTRB(0, _haut, taille.width, _bas)),
    );
    canvas.drawPath(
      courbe,
      Paint()
        ..color = _vert
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    final repere = points[indexChoisi];
    final tirets = Paint()
      ..color = const Color(0xFFC9CED6)
      ..strokeWidth = 1;
    for (var y = _debutTirets; y < _bas; y += 6) {
      canvas.drawLine(
        Offset(repere.dx, y),
        Offset(repere.dx, (y + 3).clamp(_debutTirets, _bas)),
        tirets,
      );
    }
    canvas.drawCircle(repere, 6, Paint()..color = Colors.white);
    canvas.drawCircle(repere, 4.5, Paint()..color = _vert);
  }

  @override
  bool shouldRepaint(_PeintreCourbe ancien) =>
      ancien.valeurs != valeurs || ancien.indexChoisi != indexChoisi;
}
