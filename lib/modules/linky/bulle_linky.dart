import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/linky.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/navigation/routeur.dart';
import '../../noyau/session/session.dart';

// Bulle de Linky, comme la version téléphone du site web (bulle-assistant.client.tsx) :
// - au repos, Linky est rangé derrière le bord de l'écran : seule une demi-bulle
//   verte avec sa tête reste visible, il ne cache pas les boutons de la page ;
// - toucher la demi-bulle le fait sortir quelques secondes, avec « Poser une
//   question à Linky » ; le toucher alors ouvre le chat en plein écran ;
// - on peut le faire glisser : lâché, il se colle au bord le plus proche et
//   repart dans sa demi-bulle ;
// - dès que la page défile, il se range.

// Défilement d'une page, signalé par EcouteDefilementLinky.
final _defilement = ValueNotifier<int>(0);

// À poser autour des pages : signale chaque défilement à la bulle de Linky.
class EcouteDefilementLinky extends StatelessWidget {
  const EcouteDefilementLinky({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollUpdateNotification>(
        onNotification: (notification) {
          if ((notification.scrollDelta ?? 0).abs() > 0.5) _defilement.value++;
          return false;
        },
        child: child,
      );
}

class BulleLinky extends ConsumerStatefulWidget {
  const BulleLinky({super.key});

  @override
  ConsumerState<BulleLinky> createState() => _BulleLinkyState();
}

class _BulleLinkyState extends ConsumerState<BulleLinky> {
  // Mêmes mesures que le site web sur téléphone.
  static const _taille = 80.0;
  static const _marge = 16.0;
  static const _largeurOnglet = 50.0;
  static const _hauteurOnglet = 52.0;
  static const _delaiRangement = Duration(seconds: 4);
  static const _duree = Duration(milliseconds: 320);
  static const _courbe = Cubic(0.22, 1, 0.36, 1);

  // Place choisie, gardée tant que l'application est ouverte : côté, et hauteur
  // relative du centre de Linky dans l'écran.
  static bool _aDroite = true;
  static double _hauteurRelative = 0.6;

  // Linky sorti de sa demi-bulle (sinon rangé derrière le bord).
  bool _sorti = false;
  Timer? _rangement;

  // Pendant le geste, Linky suit le doigt (coin haut gauche).
  Offset? _enGlissement;

  @override
  void initState() {
    super.initState();
    _defilement.addListener(_ranger);
  }

  @override
  void dispose() {
    _defilement.removeListener(_ranger);
    _rangement?.cancel();
    super.dispose();
  }

  void _ranger() {
    _rangement?.cancel();
    if (_sorti && _enGlissement == null && mounted) setState(() => _sorti = false);
  }

  void _sortir() {
    setState(() => _sorti = true);
    _rangement?.cancel();
    _rangement = Timer(_delaiRangement, _ranger);
  }

  // Pages où Linky n'apparaît pas : hors connexion, dans le chat lui-même et pendant une visio.
  bool _visibleSur(String chemin) =>
      !Routes.publiques.contains(chemin) &&
      !chemin.startsWith(Routes.prefixeLegal) &&
      !chemin.startsWith(Routes.linky) &&
      !RegExp(r'^/rendez-vous/[^/]+/visio').hasMatch(chemin);

  // Hauteurs permises pour le centre de Linky : sous l'en-tête, au-dessus de la barre du bas.
  ({double haut, double bas}) _limites(MediaQueryData ecran) => (
        haut: ecran.padding.top + 72 + _taille / 2,
        bas: ecran.size.height - ecran.padding.bottom - 64 - _taille / 2 - 8,
      );

  double _centreY(MediaQueryData ecran) {
    final limites = _limites(ecran);
    return (_hauteurRelative * ecran.size.height).clamp(limites.haut, math.max(limites.haut, limites.bas));
  }

  void _ouvrir(GoRouter routeur) {
    _rangement?.cancel();
    setState(() => _sorti = false);
    routeur.push(Routes.versLinky(routeur.routerDelegate.currentConfiguration.uri.toString()));
  }

  // Lâché : collé au bord le plus proche, puis rangé dans sa demi-bulle de ce côté.
  void _relacher(MediaQueryData ecran) {
    final position = _enGlissement;
    if (position == null) return;
    final limites = _limites(ecran);
    _rangement?.cancel();
    setState(() {
      _aDroite = position.dx + _taille / 2 > ecran.size.width / 2;
      _hauteurRelative = (position.dy + _taille / 2).clamp(limites.haut, math.max(limites.haut, limites.bas)) / ecran.size.height;
      _enGlissement = null;
      _sorti = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final routeur = ref.watch(routeurProvider);
    final connecte = ref.watch(sessionProvider) == EtatSession.connectee;
    final ecran = MediaQuery.of(context);

    return ListenableBuilder(
      listenable: routeur.routerDelegate,
      builder: (context, _) {
        final chemin = routeur.routerDelegate.currentConfiguration.uri.path;
        // Clavier ouvert : Linky disparaît pour ne pas cacher la saisie.
        if (!connecte || !_visibleSur(chemin) || ecran.viewInsets.bottom > 0) return const SizedBox.shrink();

        final centreY = _centreY(ecran);
        final xSorti = _aDroite ? ecran.size.width - _taille - _marge : _marge;
        // Rangé : poussé au-delà du bord, comme sur le site.
        final xRange = _aDroite ? ecran.size.width + 24 : -_taille - 24;
        final glisse = _enGlissement != null;
        final visible = _sorti || glisse;
        final position = _enGlissement ?? Offset(visible ? xSorti : xRange, centreY - _taille / 2);

        return Stack(
          children: [
            // Demi-bulle verte collée au bord, à la hauteur de Linky, pendant qu'il est rangé.
            AnimatedPositioned(
              duration: _duree,
              curve: _courbe,
              top: centreY - _hauteurOnglet / 2,
              left: _aDroite ? null : (visible ? -_largeurOnglet : 0),
              right: _aDroite ? (visible ? -_largeurOnglet : 0) : null,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: visible ? 0 : 1,
                child: IgnorePointer(
                  ignoring: visible,
                  child: Semantics(
                    button: true,
                    label: 'Afficher Linky',
                    child: GestureDetector(onTap: _sortir, child: _DemiBulle(aDroite: _aDroite)),
                  ),
                ),
              ),
            ),
            // « Poser une question à Linky », à côté de lui quand il est sorti.
            if (_sorti && !glisse)
              Positioned(
                top: centreY,
                left: _aDroite ? null : xSorti + _taille + 12,
                right: _aDroite ? ecran.size.width - xSorti + 12 : null,
                child: FractionalTranslation(
                  translation: const Offset(0, -0.5),
                  child: GestureDetector(onTap: () => _ouvrir(routeur), child: const _Etiquette()),
                ),
              ),
            AnimatedPositioned(
              duration: glisse ? Duration.zero : _duree,
              curve: _courbe,
              left: position.dx,
              top: position.dy,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 240),
                opacity: visible ? 1 : 0,
                child: IgnorePointer(
                  ignoring: !visible,
                  child: Semantics(
                    button: true,
                    label: "Ouvrir Linky, l'assistant CNX LINK",
                    child: GestureDetector(
                      onTap: () => _ouvrir(routeur),
                      onPanStart: (_) {
                        _rangement?.cancel();
                        setState(() => _enGlissement = position);
                      },
                      onPanUpdate: (details) => setState(() => _enGlissement = (_enGlissement ?? position) + details.delta),
                      onPanEnd: (_) => _relacher(ecran),
                      onPanCancel: () => _relacher(ecran),
                      child: const _Mascotte(taille: _taille),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// Linky qui cligne des yeux, sans rond, avec une ombre qui suit sa silhouette.
class _Mascotte extends StatelessWidget {
  const _Mascotte({required this.taille});

  final double taille;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: taille,
      child: Stack(
        children: [
          Transform.translate(
            offset: const Offset(0, 6),
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(Color(0x59111928), BlendMode.srcIn),
                child: ImageLinky(ExpressionLinky.clignement, taille: taille),
              ),
            ),
          ),
          ImageLinky(ExpressionLinky.clignement, taille: taille, description: 'Linky'),
        ],
      ),
    );
  }
}

// Demi-bulle verte, bord blanc sauf côté écran, avec la tête de Linky.
class _DemiBulle extends StatelessWidget {
  const _DemiBulle({required this.aDroite});

  final bool aDroite;

  @override
  Widget build(BuildContext context) {
    const blanc = BorderSide(color: Colors.white, width: 2);
    return Container(
      width: _BulleLinkyState._largeurOnglet,
      height: _BulleLinkyState._hauteurOnglet,
      padding: EdgeInsets.only(left: aDroite ? 4 : 0, right: aDroite ? 0 : 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: const RadialGradient(center: Alignment(-0.3, -0.4), radius: 0.9, colors: [Color(0xFF12B86A), Color(0xFF099955)]),
        border: Border(top: blanc, bottom: blanc, left: aDroite ? blanc : BorderSide.none, right: aDroite ? BorderSide.none : blanc),
        borderRadius: aDroite
            ? const BorderRadius.horizontal(left: Radius.circular(26))
            : const BorderRadius.horizontal(right: Radius.circular(26)),
        boxShadow: const [BoxShadow(color: Color(0x59099955), blurRadius: 16, offset: Offset(0, 6))],
      ),
      child: const ImageLinky(ExpressionLinky.tete, taille: 36),
    );
  }
}

// Étiquette sombre à côté de Linky ; un appui ouvre le chat.
class _Etiquette extends StatelessWidget {
  const _Etiquette();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      builder: (context, valeur, enfant) => Opacity(opacity: valeur, child: enfant),
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - _BulleLinkyState._taille - 60),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFF111928),
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [BoxShadow(color: Color(0x40111928), blurRadius: 24, offset: Offset(0, 10))],
        ),
        child: const Text(
          'POSER UNE QUESTION À LINKY',
          style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.4, height: 1.35),
        ),
      ),
    );
  }
}
