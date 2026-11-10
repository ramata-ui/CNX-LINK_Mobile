import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/linky.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/navigation/routeur.dart';
import '../../noyau/session/session.dart';

// Bulle de Linky, à la manière de Meta AI dans WhatsApp : une petite bulle ronde
// avec sa tête, posée juste au-dessus du bouton rond de la page (« Nouveau
// rendez-vous », « Nouvelle requête »), ou à sa place quand la page n'en a pas.
// On peut la déplacer : lâchée, elle se recolle au bord le plus proche.
// Un appui ouvre la conversation avec Linky.

// Pages où la bulle s'affiche : les listes, jamais une page avec une saisie ou
// un bouton en bas qu'elle cacherait.
const _pagesAvecLinky = {
  Routes.tableauDeBord,
  Routes.pipeline,
  Routes.rendezVous,
  Routes.documents,
  Routes.profil,
  Routes.requetes,
  Routes.annonces,
  Routes.notifications,
};

// Onglets de la barre du bas : la bulle se pose au-dessus de la barre.
const _onglets = {Routes.tableauDeBord, Routes.pipeline, Routes.rendezVous, Routes.documents, Routes.profil};

// Pages avec un bouton rond « + » en bas à droite : la bulle se pose au-dessus.
const _pagesAvecBoutonRond = {Routes.rendezVous, Routes.requetes};

class BulleLinky extends ConsumerStatefulWidget {
  const BulleLinky({super.key});

  @override
  ConsumerState<BulleLinky> createState() => _BulleLinkyState();
}

class _BulleLinkyState extends ConsumerState<BulleLinky> {
  static const _taille = 48.0;
  static const _hauteurBarreBas = 56.0;
  static const _tailleBoutonRond = 56.0;
  static const _marge = 16.0;

  // Place choisie par la personne, gardée tant que l'application est ouverte :
  // côté, et décalage vertical par rapport à la place prévue (0 = au-dessus du bouton).
  static bool _aDroite = true;
  static double _decalage = 0;

  // Pendant le geste, la bulle suit le doigt (coin haut gauche).
  Offset? _enGlissement;

  // Haut de la bulle à sa place prévue : au-dessus du bouton rond, ou à sa place.
  double _hautPrevu(MediaQueryData ecran, String chemin) {
    final bas = ecran.padding.bottom + (_onglets.contains(chemin) ? _hauteurBarreBas : 0) + _marge;
    final auDessusDuBouton = _pagesAvecBoutonRond.contains(chemin) ? _tailleBoutonRond + 12 : (_tailleBoutonRond - _taille) / 2;
    return ecran.size.height - bas - auDessusDuBouton - _taille;
  }

  ({double haut, double bas}) _limites(MediaQueryData ecran, String chemin) {
    final basPage = ecran.size.height - ecran.padding.bottom - (_onglets.contains(chemin) ? _hauteurBarreBas : 0) - _marge - _taille;
    return (haut: ecran.padding.top + 76, bas: basPage);
  }

  void _ouvrir(GoRouter routeur) => routeur.push(Routes.versLinky(routeur.routerDelegate.currentConfiguration.uri.toString()));

  void _relacher(MediaQueryData ecran, String chemin) {
    final position = _enGlissement;
    if (position == null) return;
    final limites = _limites(ecran, chemin);
    setState(() {
      _aDroite = position.dx + _taille / 2 > ecran.size.width / 2;
      final haut = position.dy.clamp(limites.haut, math.max(limites.haut, limites.bas));
      _decalage = haut - _hautPrevu(ecran, chemin);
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
        // Clavier ouvert : la bulle s'efface pour ne rien cacher.
        if (!connecte || !_pagesAvecLinky.contains(chemin) || ecran.viewInsets.bottom > 0) return const SizedBox.shrink();

        final limites = _limites(ecran, chemin);
        // Alignée sur le centre du bouton rond (56 px) de la page.
        final droite = _marge + (_tailleBoutonRond - _taille) / 2;
        final repos = Offset(
          _aDroite ? ecran.size.width - droite - _taille : droite,
          (_hautPrevu(ecran, chemin) + _decalage).clamp(limites.haut, math.max(limites.haut, limites.bas)),
        );
        final glisse = _enGlissement != null;
        final position = _enGlissement ?? repos;

        return Stack(
          children: [
            AnimatedPositioned(
              duration: glisse ? Duration.zero : const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              left: position.dx,
              top: position.dy,
              child: Semantics(
                button: true,
                label: 'Demander à Linky',
                child: Tooltip(
                  message: 'Demander à Linky',
                  child: GestureDetector(
                    onTap: () => _ouvrir(routeur),
                    onPanStart: (_) => setState(() => _enGlissement = position),
                    onPanUpdate: (details) => setState(() => _enGlissement = (_enGlissement ?? position) + details.delta),
                    onPanEnd: (_) => _relacher(ecran, chemin),
                    onPanCancel: () => _relacher(ecran, chemin),
                    child: AnimatedScale(
                      scale: glisse ? 1.1 : 1,
                      duration: const Duration(milliseconds: 150),
                      child: const BouleLinky(taille: _taille),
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

// Tête de Linky dans un rond blanc cerclé de vert : la bulle, et l'avatar du chat.
class BouleLinky extends StatelessWidget {
  const BouleLinky({super.key, required this.taille, this.expression = ExpressionLinky.clignement, this.avecOmbre = true});

  final double taille;
  final ExpressionLinky expression;
  final bool avecOmbre;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: taille,
      height: taille,
      padding: EdgeInsets.all(taille * 0.05),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF12B86A), Color(0xFF077A44)]),
        boxShadow: avecOmbre ? const [BoxShadow(color: Color(0x40111928), blurRadius: 12, offset: Offset(0, 4))] : null,
      ),
      child: Container(
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.bottomCenter,
        child: ImageLinky(expression, taille: taille * 0.82),
      ),
    );
  }
}
