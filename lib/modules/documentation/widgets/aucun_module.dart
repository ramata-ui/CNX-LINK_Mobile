import 'package:flutter/material.dart';

import '../../../composants/etats_affichage.dart';
import '../../../composants/linky.dart';

// Aucun module à montrer : recherche sans résultat (Linky réfléchit), ou
// aucun module ouvert au rôle.
class AucunModule extends StatelessWidget {
  const AucunModule({super.key, required this.recherche});

  final String recherche;

  @override
  Widget build(BuildContext context) {
    final terme = recherche.trim();
    final sansRecherche = terme.isEmpty;
    return SizedBox(
      height: 300,
      child: AffichageVide(
        linky: sansRecherche ? null : ExpressionLinky.reflechit,
        icone: Icons.menu_book_outlined,
        titre: sansRecherche ? 'Aucun article' : 'Aucun résultat',
        texte: sansRecherche
            ? "Aucun module de l'aide n'est ouvert à votre rôle."
            : 'Aucun résultat pour « $terme ». '
                  "Essayez un autre mot, ou le nom d'un bouton de l'écran.",
      ),
    );
  }
}
