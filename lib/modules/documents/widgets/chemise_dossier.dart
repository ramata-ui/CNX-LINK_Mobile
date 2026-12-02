import 'package:flutter/material.dart';

// Teinte d'une chemise : verte pour le pipeline, bleue pour « Autres ».
enum TeinteChemise {
  verte(Color(0xFF9FD3B6), Color(0xEDCFE8DA), Color(0xFF0F3D2A), Color(0xFF2F5D47)),
  bleue(Color(0xFFC9D6F2), Color(0xF0E2E9F8), Color(0xFF1E2F57), Color(0xFF3D4E78));

  const TeinteChemise(this.dos, this.devant, this.titre, this.details);

  final Color dos;
  final Color devant;
  final Color titre;
  final Color details;
}

// Chemise cartonnée comme sur la maquette : le dos avec son onglet, une ou
// deux feuilles qui dépassent, et le devant translucide qui porte le nom.
class ChemiseDossier extends StatelessWidget {
  const ChemiseDossier({
    super.key,
    required this.titre,
    required this.details,
    required this.surAppui,
    this.teinte = TeinteChemise.verte,
    this.feuilles = 2,
    this.avecTexte = true,
  });

  final String titre;
  final String details;
  final VoidCallback surAppui;
  final TeinteChemise teinte;
  final int feuilles;

  // Sans texte : petite chemise de la grille, le nom est écrit dessous.
  final bool avecTexte;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$titre, $details',
      child: GestureDetector(
        onTap: surAppui,
        child: LayoutBuilder(
          builder: (context, contraintes) {
            final hauteur = contraintes.maxHeight;
            return Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _DosChemise(teinte.dos))),
                if (feuilles > 0)
                  _Feuille(haut: hauteur * 0.16, angle: -0.07, couleur: Colors.white),
                if (feuilles > 1)
                  _Feuille(haut: hauteur * 0.19, angle: 0.05, couleur: const Color(0xFFF4F6F5)),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: hauteur * 0.6,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 8, 12, 12),
                    alignment: Alignment.bottomLeft,
                    decoration: BoxDecoration(
                      color: teinte.devant,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (avecTexte) ...[
                          Text(
                            titre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: teinte.titre,
                            ),
                          ),
                          Text(
                            details,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5, color: teinte.details),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Feuille extends StatelessWidget {
  const _Feuille({required this.haut, required this.angle, required this.couleur});

  final double haut;
  final double angle;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 18,
      right: 16,
      top: haut,
      height: 40,
      child: Transform.rotate(
        angle: angle,
        child: DecoratedBox(
          decoration: BoxDecoration(color: couleur, borderRadius: BorderRadius.circular(6)),
        ),
      ),
    );
  }
}

// Dos de la chemise : rectangle arrondi avec l'onglet en haut à gauche.
class _DosChemise extends CustomPainter {
  const _DosChemise(this.couleur);

  final Color couleur;

  @override
  void paint(Canvas canvas, Size taille) {
    final rayon = (taille.shortestSide * 0.1).clamp(8.0, 14.0);
    final onglet = taille.width * 0.36;
    final hautOnglet = (taille.height * 0.11).clamp(8.0, 14.0);
    final chemin = Path()
      ..moveTo(0, rayon + hautOnglet)
      ..lineTo(0, rayon)
      ..quadraticBezierTo(0, 0, rayon, 0)
      ..lineTo(onglet, 0)
      ..lineTo(onglet + hautOnglet, hautOnglet)
      ..lineTo(taille.width - rayon, hautOnglet)
      ..quadraticBezierTo(taille.width, hautOnglet, taille.width, hautOnglet + rayon)
      ..lineTo(taille.width, taille.height - rayon)
      ..quadraticBezierTo(taille.width, taille.height, taille.width - rayon, taille.height)
      ..lineTo(rayon, taille.height)
      ..quadraticBezierTo(0, taille.height, 0, taille.height - rayon)
      ..close();
    canvas.drawPath(chemin, Paint()..color = couleur);
  }

  @override
  bool shouldRepaint(_DosChemise ancien) => ancien.couleur != couleur;
}
