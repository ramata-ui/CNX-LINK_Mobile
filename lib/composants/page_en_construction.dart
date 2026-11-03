import 'package:flutter/material.dart';

import 'entete.dart';
import 'etats_affichage.dart';

// Page provisoire affichée tant que le module correspondant n'est pas codé.
// Chaque route du routeur pointe ici en attendant son vrai écran.
class PageEnConstruction extends StatelessWidget {
  const PageEnConstruction({super.key, required this.titre, this.avecRetour = false});

  final String titre;
  final bool avecRetour;

  @override
  Widget build(BuildContext context) {
    final contenu = Column(
      children: [
        Entete(titre: titre, avecRetour: avecRetour),
        const Expanded(
          child: AffichageVide(
            icone: Icons.construction_rounded,
            titre: 'Bientôt disponible',
            texte: 'Cette page est en cours de développement.',
          ),
        ),
      ],
    );

    // Les onglets sont déjà dans le Scaffold de la coquille ; les autres pages ont le leur.
    return avecRetour ? Scaffold(body: contenu) : contenu;
  }
}
