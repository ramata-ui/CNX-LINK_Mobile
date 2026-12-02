import 'package:flutter/material.dart';

import '../../../composants/linky.dart';
import '../../../composants/linky_grand.dart';
import '../../../composants/marque_landing.dart';

// En-tête des écrans d'accès : Linky au centre, posé sur une ellipse vert doux,
// avec le logo et le nom « CNX Link » en haut à gauche (connexion) ou le bouton
// retour rond à leur place. Avec `animation`, Linky est l'animation de la
// présentation (son rond et son ombre compris, sans bonnet de Noël).
class EnteteAcces extends StatelessWidget {
  const EnteteAcces({
    super.key,
    required this.linky,
    this.animation,
    this.surRetour,
    this.avecNom = false,
  });

  final ExpressionLinky linky;
  final String? animation;
  final VoidCallback? surRetour;
  final bool avecNom;

  @override
  Widget build(BuildContext context) {
    final haut = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: haut + 290,
      child: Stack(
        children: [
          if (animation != null)
            Positioned(
              left: 0,
              right: 0,
              top: haut + 40,
              bottom: 0,
              child: Center(child: ImageLinky.fichier(animation!, taille: 250)),
            )
          else ...[
            const Positioned(left: 0, right: 0, bottom: 8, child: Center(child: _Ellipse())),
            Positioned(
              left: 0,
              right: 0,
              bottom: 24,
              child: Center(child: LinkyGrand(linky, taille: 220)),
            ),
          ],
          if (avecNom) Positioned(left: 24, top: haut + 18, child: const _Marque()),
          if (surRetour != null)
            Positioned(left: 20, top: haut + 12, child: _BoutonRetour(surAppui: surRetour!)),
        ],
      ),
    );
  }
}

class _Ellipse extends StatelessWidget {
  const _Ellipse();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      height: 66,
      decoration: const BoxDecoration(
        color: CouleursMarque.vertDoux,
        borderRadius: BorderRadius.all(Radius.elliptical(150, 33)),
      ),
    );
  }
}

// Symbole CNX Link puis le nom, « Link » en vert.
class _Marque extends StatelessWidget {
  const _Marque();

  @override
  Widget build(BuildContext context) {
    final style = styleOutfit(taille: 22, graisse: 700, couleur: CouleursMarque.encre);
    return Semantics(
      label: 'CNX Link',
      excludeSemantics: true,
      child: Row(
        children: [
          Image.asset('assets/images/logo_icone.png', width: 26, height: 26),
          const SizedBox(width: 8),
          Text.rich(
            TextSpan(
              text: 'CNX ',
              style: style,
              children: const [
                TextSpan(text: 'Link', style: TextStyle(color: CouleursMarque.vertCnx)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BoutonRetour extends StatelessWidget {
  const _BoutonRetour({required this.surAppui});

  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Retour',
      onPressed: surAppui,
      style: IconButton.styleFrom(
        backgroundColor: CouleursMarque.grisFond,
        fixedSize: const Size(44, 44),
      ),
      icon: const Icon(Icons.chevron_left_rounded, color: CouleursMarque.encre, size: 26),
    );
  }
}
