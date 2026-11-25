import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

// Assombrit l'écran sauf autour de la cible, cerclée de vert, comme le
// projecteur du site. Sans cible, tout l'écran est voilé.
class PeintreProjecteur extends CustomPainter {
  const PeintreProjecteur({this.cible});

  final Rect? cible;

  static const _marge = 6.0;

  @override
  void paint(Canvas canvas, Size taille) {
    final voile = Path()..addRect(Offset.zero & taille);
    final zone = cible;
    if (zone == null) {
      canvas.drawPath(voile, Paint()..color = const Color(0x99111928));
      return;
    }
    final trou = RRect.fromRectAndRadius(zone.inflate(_marge), const Radius.circular(14));
    canvas
      ..drawPath(
        Path.combine(PathOperation.difference, voile, Path()..addRRect(trou)),
        Paint()..color = const Color(0x99111928),
      )
      ..drawRRect(
        trou,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = CouleursCnx.primaireVif,
      );
  }

  @override
  bool shouldRepaint(PeintreProjecteur ancien) => ancien.cible != cible;
}
