import 'package:flutter/material.dart';

import '../../../composants/marque_landing.dart';

// En-tête des écrans d'accès : panneau gris clair arrondi en bas, symbole CNX
// dans un rond blanc, nom « CNX Link » en dessous si demandé, bouton retour à gauche.
class EnteteAcces extends StatelessWidget {
  const EnteteAcces({super.key, this.surRetour, this.avecNom = false});

  final VoidCallback? surRetour;
  final bool avecNom;

  @override
  Widget build(BuildContext context) {
    final haut = MediaQuery.paddingOf(context).top;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: CouleursMarque.grisFond,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, haut + 22, 20, 26),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LogoRond(taille: 80),
                  if (avecNom) ...[
                    const SizedBox(height: 14),
                    // Le nom seul : le symbole est déjà dans le rond.
                    Text.rich(
                      TextSpan(
                        text: 'CNX ',
                        style: styleOutfit(
                          taille: 20,
                          graisse: 700,
                          couleur: CouleursMarque.vertCnx,
                        ),
                        children: [
                          TextSpan(
                            text: 'Link',
                            style: styleOutfit(
                              taille: 20,
                              graisse: 500,
                              couleur: CouleursMarque.ardoise,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (surRetour != null)
            Positioned(
              left: 16,
              top: haut + 12,
              child: _BoutonRetour(surAppui: surRetour!),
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
        backgroundColor: Colors.white,
        side: const BorderSide(color: CouleursMarque.bordureBouton, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        fixedSize: const Size(40, 40),
        minimumSize: const Size(40, 40),
      ),
      icon: const Icon(Icons.arrow_back_rounded, color: CouleursMarque.encre, size: 20),
    );
  }
}
