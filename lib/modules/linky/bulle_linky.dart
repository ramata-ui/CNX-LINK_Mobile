import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/linky.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/navigation/routeur.dart';
import '../../noyau/session/session.dart';

// Bulle flottante de Linky, comme sur le site web : sa tête flotte au-dessus de
// toutes les pages, se déplace au doigt et se colle au bord le plus proche.
// Un appui ouvre le chat en plein écran.
class BulleLinky extends ConsumerStatefulWidget {
  const BulleLinky({super.key});

  @override
  ConsumerState<BulleLinky> createState() => _BulleLinkyState();
}

class _BulleLinkyState extends ConsumerState<BulleLinky> with SingleTickerProviderStateMixin {
  // Taille de la bulle sur téléphone, comme le site web.
  static const _taille = 80.0;
  static const _marge = 8.0;

  // Place choisie, gardée tant que l'application est ouverte : côté (gauche ou
  // droite) et hauteur relative dans l'écran.
  static bool _aDroite = true;
  static double _hauteurRelative = 0.62;

  // Pendant le geste, la bulle suit le doigt sans animation.
  Offset? _enGlissement;

  late final _flottement = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);

  @override
  void dispose() {
    _flottement.dispose();
    super.dispose();
  }

  // Pages où la bulle se range : hors connexion, dans le chat lui-même et pendant une visio.
  bool _visibleSur(String chemin) =>
      !Routes.publiques.contains(chemin) &&
      !chemin.startsWith(Routes.prefixeLegal) &&
      !chemin.startsWith(Routes.linky) &&
      !RegExp(r'^/rendez-vous/[^/]+/visio').hasMatch(chemin);

  ({double haut, double bas}) _limites(MediaQueryData ecran) => (
        haut: ecran.padding.top + 64,
        // Au-dessus de la barre du bas.
        bas: ecran.size.height - ecran.padding.bottom - 64 - _taille - _marge,
      );

  void _ouvrir(GoRouter routeur) {
    final chemin = routeur.routerDelegate.currentConfiguration.uri.toString();
    routeur.push(Routes.versLinky(chemin));
  }

  void _relacher(MediaQueryData ecran) {
    final position = _enGlissement;
    if (position == null) return;
    final limites = _limites(ecran);
    setState(() {
      _aDroite = position.dx + _taille / 2 > ecran.size.width / 2;
      final y = position.dy.clamp(limites.haut, math.max(limites.haut, limites.bas));
      _hauteurRelative = y / ecran.size.height;
      _enGlissement = null;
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
        // Clavier ouvert : la bulle se range pour ne pas cacher la saisie.
        final visible = connecte && _visibleSur(chemin) && ecran.viewInsets.bottom == 0;
        if (!visible) return const SizedBox.shrink();

        final limites = _limites(ecran);
        final repos = Offset(
          _aDroite ? ecran.size.width - _taille - _marge : _marge,
          (_hauteurRelative * ecran.size.height).clamp(limites.haut, math.max(limites.haut, limites.bas)),
        );
        final position = _enGlissement ?? repos;

        return Stack(
          children: [
            AnimatedPositioned(
              duration: _enGlissement == null ? const Duration(milliseconds: 320) : Duration.zero,
              curve: Curves.easeOutCubic,
              left: position.dx,
              top: position.dy,
              child: Semantics(
                button: true,
                label: 'Demander à Linky',
                child: GestureDetector(
                  onTap: () => _ouvrir(routeur),
                  onPanStart: (_) => setState(() => _enGlissement = position),
                  onPanUpdate: (details) => setState(() => _enGlissement = (_enGlissement ?? position) + details.delta),
                  onPanEnd: (_) => _relacher(ecran),
                  onPanCancel: () => _relacher(ecran),
                  child: AnimatedBuilder(
                    animation: _flottement,
                    // Sa tête flotte doucement de haut en bas, sauf pendant le geste.
                    builder: (context, enfant) => Transform.translate(
                      offset: Offset(0, _enGlissement == null ? -4 + 8 * Curves.easeInOut.transform(_flottement.value) : 0),
                      child: enfant,
                    ),
                    child: const SizedBox(
                      width: _taille,
                      height: _taille,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: Color(0x33099955), blurRadius: 18, spreadRadius: -6, offset: Offset(0, 8))],
                        ),
                        child: ImageLinky(ExpressionLinky.clignement, taille: _taille),
                      ),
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
