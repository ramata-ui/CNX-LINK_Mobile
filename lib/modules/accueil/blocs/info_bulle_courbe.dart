import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

// Bulle sombre posée au-dessus du point touché de la courbe, avec une petite pointe
// vers le bas. Elle suit le doigt et reste toujours dans la largeur du graphique.
class InfoBulleCourbe extends StatelessWidget {
  const InfoBulleCourbe({
    super.key,
    required this.x,
    required this.largeur,
    required this.valeur,
    required this.date,
  });

  // Abscisse du point choisi et largeur du graphique.
  final double x;
  final double largeur;
  final String valeur;
  final String date;

  static const largeurBulle = 112.0;
  static const hauteurBulle = 40.0;
  static const _pointe = 6.0;
  static const _duree = Duration(milliseconds: 120);

  @override
  Widget build(BuildContext context) {
    final gauche = (x - largeurBulle / 2).clamp(0.0, largeur - largeurBulle);
    final pointe = x.clamp(_pointe * 2, largeur - _pointe * 2) - _pointe;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedPositioned(
          duration: _duree,
          left: gauche,
          top: 0,
          width: largeurBulle,
          height: hauteurBulle,
          child: _Bulle(valeur: valeur, date: date),
        ),
        AnimatedPositioned(
          duration: _duree,
          left: pointe,
          top: hauteurBulle - 0.5,
          child: CustomPaint(size: const Size(_pointe * 2, _pointe), painter: _PeintrePointe()),
        ),
      ],
    );
  }
}

class _Bulle extends StatelessWidget {
  const _Bulle({required this.valeur, required this.date});

  final String valeur;
  final String date;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: CouleursCnx.texte,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(color: Color(0x26111928), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            valeur,
            style: const TextStyle(
              fontSize: 13,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          Text(date, style: const TextStyle(fontSize: 11, height: 1.2, color: Color(0xB3FFFFFF))),
        ],
      ),
    );
  }
}

class _PeintrePointe extends CustomPainter {
  @override
  void paint(Canvas canvas, Size taille) {
    final chemin = Path()
      ..moveTo(0, 0)
      ..lineTo(taille.width, 0)
      ..lineTo(taille.width / 2, taille.height)
      ..close();
    canvas.drawPath(chemin, Paint()..color = CouleursCnx.texte);
  }

  @override
  bool shouldRepaint(_PeintrePointe ancien) => false;
}
