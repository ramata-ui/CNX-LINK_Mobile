import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

// Charte de la nouvelle landing CNX 4.0 (brand book, site web du 13/11/2026,
// components/login/landing/nouvelleLanding.module.css) : vert profond, sphère de
// l'Intelligence Convergente, vagues lumineuses et police Outfit. Sert aux
// écrans de démarrage, de présentation et d'accès.

abstract final class CouleursMarque {
  static const vertCnx = Color(0xFF1D7852);
  static const vertProfond = Color(0xFF024534);
  static const vertVif = Color(0xFF18A061);
  static const vertPale = Color(0xFFF1F6F3);
  static const menthe = Color(0xFF6BC5A3);
  static const ardoise = Color(0xFF5B647B);
  static const encre = Color(0xFF231F20);
  static const bordureChamp = Color(0xFFE2E5E9);
  static const bordureBouton = Color(0xFFD8DCE1);
  static const trait = Color(0xFFE8EAED);
  static const indication = Color(0xFF9AA1B1);

  // Gris clairs des écrans d'accueil et d'accès : le vert reste pour les accents.
  static const grisFond = Color(0xFFF3F4F6);
  static const grisBulle = Color(0xFFF1F3F5);

  // Présentation : fond vert très clair (celui des vidéos de Linky), bouton secondaire.
  static const fondPresentation = Color(0xFFEDF4F0);
  static const vertDoux = Color(0xFFDCE9E1);
}

// Symbole CNX Link dans un rond blanc, posé sur les panneaux gris clair.
class LogoRond extends StatelessWidget {
  const LogoRond({super.key, this.taille = 96});

  final double taille;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: taille,
      height: taille,
      padding: EdgeInsets.all(taille * 0.22),
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Color(0x0F000000), blurRadius: 18, offset: Offset(0, 6))],
      ),
      child: Image.asset('assets/images/logo_icone.png', semanticLabel: 'CNX Link'),
    );
  }
}

// Nom « CNX 4.0 » écrit en texte : « CNX » foncé, « 4.0 » vert, pour les fonds clairs.
class MotCnx extends StatelessWidget {
  const MotCnx({super.key, this.taille = 18});

  final double taille;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: 'CNX ',
        style: styleOutfit(taille: taille, graisse: 700, couleur: CouleursMarque.encre),
        children: [
          TextSpan(
            text: '4.0',
            style: styleOutfit(taille: taille, graisse: 700, couleur: CouleursMarque.vertCnx),
          ),
        ],
      ),
      semanticsLabel: 'CNX 4.0',
    );
  }
}

// Police variable Outfit : la graisse passe par l'axe « wght » pour être rendue telle quelle.
TextStyle styleOutfit({
  double taille = 15,
  int graisse = 400,
  Color? couleur,
  double? hauteur,
  double? espacement,
}) {
  return TextStyle(
    fontFamily: 'Outfit',
    fontSize: taille,
    fontWeight: FontWeight.values[(graisse ~/ 100 - 1).clamp(0, 8)],
    fontVariations: [FontVariation.weight(graisse.toDouble())],
    color: couleur,
    height: hauteur,
    letterSpacing: espacement,
  );
}

// Secondes écoulées depuis l'affichage, pour les animations en boucle. Arrêté quand
// le téléphone demande moins d'animations (comme prefers-reduced-motion sur le site).
mixin _HorlogeMarque<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  final secondes = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker(
    (ecoule) => secondes.value = ecoule.inMicroseconds / 1e6,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduire = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduire && _ticker.isActive) _ticker.stop();
    if (!reduire && !_ticker.isActive) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    secondes.dispose();
    super.dispose();
  }
}

// Fond du Hero : vert profond, halo en haut à droite et deux vagues lumineuses qui ondulent en bas.
class FondMarque extends StatefulWidget {
  const FondMarque({super.key, this.vagues = true, this.child});

  final bool vagues;
  final Widget? child;

  @override
  State<FondMarque> createState() => _FondMarqueState();
}

class _FondMarqueState extends State<FondMarque>
    with SingleTickerProviderStateMixin, _HorlogeMarque {
  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: CouleursMarque.vertProfond,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned(
            top: -280,
            right: -240,
            width: 760,
            height: 760,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [Color(0x8C1D7852), Color(0x001D7852)],
                  stops: [0, 0.65],
                ),
              ),
            ),
          ),
          if (widget.vagues)
            Positioned.fill(
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: FractionallySizedBox(
                    heightFactor: 0.62,
                    child: CustomPaint(painter: _PeintreVagues(secondes)),
                  ),
                ),
              ),
            ),
          ?widget.child,
        ],
      ),
    );
  }
}

// Courbes du site (viewBox 1200 × 420), étirées à la taille de l'écran.
class _PeintreVagues extends CustomPainter {
  _PeintreVagues(this.secondes) : super(repaint: secondes);

  final ValueNotifier<double> secondes;

  static Path _courbe(Size t, double decalage, {required bool fermee, bool lente = false}) {
    double x(double v) => v / 1200 * t.width;
    double y(double v) => v / 420 * t.height + decalage;
    final chemin = Path()..moveTo(x(0), y(lente ? 408 : 400));
    if (lente) {
      chemin
        ..cubicTo(x(320), y(402), x(580), y(352), x(780), y(262))
        ..cubicTo(x(960), y(182), x(1090), y(104), x(1200), y(48));
    } else {
      chemin
        ..cubicTo(x(300), y(396), x(560), y(330), x(760), y(236))
        ..cubicTo(x(940), y(152), x(1080), y(78), x(1200), y(22));
    }
    if (fermee) {
      chemin
        ..lineTo(t.width, t.height)
        ..lineTo(0, t.height)
        ..close();
    }
    return chemin;
  }

  @override
  void paint(Canvas canvas, Size taille) {
    final s = secondes.value;
    // Respiration de l'ensemble (9 s), ondulation de la vague (11 s) et de la vague lente (14 s).
    final respiration = 0.35 + 0.27 * (0.5 - 0.5 * math.cos(2 * math.pi * s / 9));
    final onde = 6 * math.cos(2 * math.pi * s / 11);
    final ondeLente = -4 + 6 * (0.5 - 0.5 * math.cos(2 * math.pi * s / 14));
    final rect = Offset.zero & taille;

    final ligne = LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: [
        CouleursMarque.vertVif.withValues(alpha: 0),
        CouleursMarque.vertVif.withValues(alpha: 0.55),
        CouleursMarque.vertVif.withValues(alpha: 0),
      ],
      stops: const [0, 0.55, 1],
    ).createShader(rect);

    // Calque de la respiration, puis un calque par vague (opacités 0,55 et 0,30 du site).
    canvas.saveLayer(rect, Paint()..color = Color.fromRGBO(0, 0, 0, respiration));
    canvas.saveLayer(rect, Paint()..color = const Color.fromRGBO(0, 0, 0, 0.55));
    canvas.drawPath(
      _courbe(taille, onde, fermee: true),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            CouleursMarque.vertVif.withValues(alpha: 0.14),
            CouleursMarque.vertVif.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
    final trait = _courbe(taille, onde, fermee: false);
    canvas.drawPath(
      trait,
      Paint()
        ..shader = ligne
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawPath(
      trait,
      Paint()
        ..shader = ligne
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.restore();
    canvas.saveLayer(rect, Paint()..color = const Color.fromRGBO(0, 0, 0, 0.30));
    canvas.drawPath(
      _courbe(taille, ondeLente, fermee: false, lente: true),
      Paint()
        ..shader = ligne
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PeintreVagues ancien) => false;
}

const motsExterieursSphere = [
  'COMPRENDRE',
  'ANTICIPER',
  'DÉCIDER',
  'OPTIMISER',
  'INNOVER',
  'TRANSFORMER',
];
const motsInterieursSphere = [
  'ANALYSER', 'APPRENDRE', 'MODÉLISER', 'SIMULER', 'AUTOMATISER', 'ORCHESTRER', 'CONNECTER', //
  'COLLABORER', 'AUGMENTER', 'ADAPTER', 'RÉSOUDRE', 'SÉCURISER', 'ACCÉLÉRER', 'CRÉER',
];

// Sphère de l'Intelligence Convergente (brand book 3.1) : disques verts qui respirent,
// deux anneaux de mots qui tournent en sens inverse, graduations et cœur blanc.
// `coeur` remplace le texte du cœur (ex. le symbole CNX au démarrage).
class SphereIntelligence extends StatefulWidget {
  const SphereIntelligence({
    super.key,
    required this.taille,
    this.ligne1 = 'INTELLIGENCE',
    this.ligne2 = 'CONVERGENTE',
    this.coeur,
  });

  final double taille;
  final String ligne1;
  final String ligne2;
  final Widget? coeur;

  @override
  State<SphereIntelligence> createState() => _SphereIntelligenceState();
}

class _SphereIntelligenceState extends State<SphereIntelligence>
    with SingleTickerProviderStateMixin, _HorlogeMarque {
  // Lettres mesurées une seule fois : seule la rotation change à chaque image.
  late final _anneauExterieur = _Anneau.mesurer(
    '${motsExterieursSphere.join(' – ')} – ',
    styleOutfit(taille: 25, graisse: 600, couleur: Colors.white),
    rayon: 258,
    longueur: 1600,
  );
  late final _anneauInterieur = _Anneau.mesurer(
    '${motsInterieursSphere.join(' – ')} – ',
    styleOutfit(taille: 12.5, graisse: 500, couleur: Colors.white.withValues(alpha: 0.88)),
    rayon: 213,
    longueur: 1320,
  );

  @override
  Widget build(BuildContext context) {
    final echelle = widget.taille / 740;
    return Semantics(
      label: '${widget.ligne1} ${widget.ligne2}'.trim(),
      child: SizedBox.square(
        dimension: widget.taille,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _PeintreSphere(
                  secondes: secondes,
                  exterieur: _anneauExterieur,
                  interieur: _anneauInterieur,
                  ligne1: widget.coeur == null ? widget.ligne1 : null,
                  ligne2: widget.coeur == null ? widget.ligne2 : null,
                ),
              ),
            ),
            if (widget.coeur != null)
              SizedBox.square(dimension: 150 * echelle, child: widget.coeur),
          ],
        ),
      ),
    );
  }
}

class _Lettre {
  const _Lettre(this.peintre, this.milieu);

  final TextPainter peintre;

  // Position du milieu de la lettre le long de l'anneau, dans les unités du dessin (740).
  final double milieu;
}

// Texte posé sur un cercle, étiré à la longueur voulue comme textLength du SVG.
class _Anneau {
  const _Anneau(this.lettres, this.rayon);

  final List<_Lettre> lettres;
  final double rayon;

  factory _Anneau.mesurer(
    String texte,
    TextStyle style, {
    required double rayon,
    required double longueur,
  }) {
    final peintres = [
      for (final caractere in texte.characters)
        TextPainter(
          text: TextSpan(text: caractere, style: style),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];
    final naturelle = peintres.fold<double>(0, (somme, p) => somme + p.width);
    final ecart = (longueur - naturelle) / peintres.length;
    var position = 0.0;
    final lettres = <_Lettre>[];
    for (final p in peintres) {
      lettres.add(_Lettre(p, position + p.width / 2));
      position += p.width + ecart;
    }
    return _Anneau(lettres, rayon);
  }

  void peindre(Canvas canvas) {
    for (final lettre in lettres) {
      // Départ à gauche, sens horaire par le haut (chemin du SVG).
      final angle = math.pi + lettre.milieu / rayon;
      canvas
        ..save()
        ..translate(300 + rayon * math.cos(angle), 300 + rayon * math.sin(angle))
        ..rotate(angle + math.pi / 2);
      final p = lettre.peintre;
      p.paint(
        canvas,
        Offset(-p.width / 2, -p.computeDistanceToActualBaseline(TextBaseline.alphabetic)),
      );
      canvas.restore();
    }
  }
}

class _PeintreSphere extends CustomPainter {
  _PeintreSphere({
    required this.secondes,
    required this.exterieur,
    required this.interieur,
    this.ligne1,
    this.ligne2,
  }) : super(repaint: secondes);

  final ValueNotifier<double> secondes;
  final _Anneau exterieur;
  final _Anneau interieur;
  final String? ligne1;
  final String? ligne2;

  static const _centre = Offset(300, 300);

  void _tourner(Canvas canvas, double angle, void Function() dessin) {
    canvas
      ..save()
      ..translate(300, 300)
      ..rotate(angle)
      ..translate(-300, -300);
    dessin();
    canvas.restore();
  }

  void _texteCoeur(Canvas canvas, String texte, double ligneDeBase) {
    final p = TextPainter(
      text: TextSpan(
        text: texte,
        style: styleOutfit(taille: 21, graisse: 700, couleur: Colors.black, espacement: 1.26),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    p.paint(
      canvas,
      Offset(
        300 - p.width / 2,
        ligneDeBase - p.computeDistanceToActualBaseline(TextBaseline.alphabetic),
      ),
    );
  }

  @override
  void paint(Canvas canvas, Size taille) {
    final s = secondes.value;
    canvas
      ..save()
      ..scale(taille.width / 740)
      ..translate(70, 70);

    // Graduations : un tour en 120 s.
    _tourner(canvas, 2 * math.pi * s / 120, () {
      final trait = Paint()
        ..color = const Color(0x42FFFFFF)
        ..strokeWidth = 1.4;
      for (var k = 0; k < 120; k++) {
        final a = k / 120 * 2 * math.pi;
        final longueur = k % 5 == 0 ? 16.0 : 8.0;
        final direction = Offset(math.cos(a), math.sin(a));
        canvas.drawLine(_centre + direction * 312, _centre + direction * (312 + longueur), trait);
      }
    });

    canvas.drawCircle(
      _centre,
      300,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0x24FFFFFF),
    );

    // Disques qui respirent (7 s), décalés l'un de l'autre.
    const disques = [
      (288.0, 0.30, 0.0),
      (235.0, 0.48, 1.2),
      (193.0, 0.70, 2.4),
      (150.0, 0.95, 3.6),
    ];
    for (final (rayon, opacite, avance) in disques) {
      final souffle = 1 + 0.0125 * (1 - math.cos(2 * math.pi * (s + avance) / 7));
      canvas.drawCircle(
        _centre,
        rayon * souffle,
        Paint()..color = CouleursMarque.vertCnx.withValues(alpha: opacite),
      );
    }

    _tourner(canvas, 2 * math.pi * s / 70, () => exterieur.peindre(canvas));
    _tourner(canvas, -2 * math.pi * s / 55, () => interieur.peindre(canvas));

    canvas.drawCircle(
      _centre,
      106,
      Paint()
        ..color = CouleursMarque.vertVif.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28),
    );
    canvas.drawCircle(_centre, 106, Paint()..color = Colors.white);
    if (ligne1 != null) _texteCoeur(canvas, ligne1!, 293);
    if (ligne2 != null) _texteCoeur(canvas, ligne2!, 320);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PeintreSphere ancien) =>
      ancien.ligne1 != ligne1 || ancien.ligne2 != ligne2;
}

// Boutons de la landing : blanc plein ou contour clair sur le vert, vert plein ou contour gris sur le blanc.
enum GenreBoutonMarque { blanc, contourClair, vert, contourGris }

class BoutonMarque extends StatelessWidget {
  const BoutonMarque({
    super.key,
    required this.libelle,
    required this.surAppui,
    this.genre = GenreBoutonMarque.vert,
    this.petit = false,
    this.enChargement = false,
  });

  final String libelle;
  final VoidCallback? surAppui;
  final GenreBoutonMarque genre;
  final bool petit;
  final bool enChargement;

  @override
  Widget build(BuildContext context) {
    final (fond, texte, bord) = switch (genre) {
      GenreBoutonMarque.blanc => (Colors.white, CouleursMarque.vertProfond, Colors.transparent),
      GenreBoutonMarque.contourClair => (Colors.transparent, Colors.white, const Color(0x99FFFFFF)),
      GenreBoutonMarque.vert => (CouleursMarque.vertCnx, Colors.white, Colors.transparent),
      GenreBoutonMarque.contourGris => (
        Colors.transparent,
        CouleursMarque.encre,
        CouleursMarque.bordureBouton,
      ),
    };
    return SizedBox(
      height: petit ? 40 : 52,
      child: TextButton(
        onPressed: enChargement ? null : surAppui,
        style: TextButton.styleFrom(
          backgroundColor: fond,
          foregroundColor: texte,
          disabledBackgroundColor: fond.withValues(alpha: fond.a * 0.6),
          disabledForegroundColor: texte,
          padding: EdgeInsets.symmetric(horizontal: petit ? 18 : 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(petit ? 9 : 10),
            side: BorderSide(color: bord, width: 1.5),
          ),
          textStyle: styleOutfit(taille: petit ? 14.5 : 15.5, graisse: 600),
        ),
        child: enChargement
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: texte),
              )
            : Text(libelle, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
