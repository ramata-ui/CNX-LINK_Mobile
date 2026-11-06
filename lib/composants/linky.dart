import 'package:flutter/material.dart';

// Linky, la mascotte de CNX LINK, reprise du site web
// (fonctionnalites/assistant/utilitaires/avatars-linky.ts) : les mêmes animations, converties en GIF (Flutter ne les jouait pas en WebP).

enum ExpressionLinky {
  // Buste qui lève le pouce : tous les toasts de succès.
  content('buste-content.gif'),
  // Tête « oups » : toasts d'erreur.
  oups('tete-oups.gif'),
  // Buste qui réfléchit : recherche sans résultat.
  reflechit('buste-reflechit.gif'),
  // Linky en pied qui saute de joie : profil complété à 100 %.
  celebre('celebre.gif');

  const ExpressionLinky(this.fichier);

  final String fichier;
}

// Comme le site web : pendant un événement qui a son jeu d'images, Linky porte
// son accessoire (ruban bleu en novembre, bonnet de Noël tout le mois de décembre).
// La date est celle du Gabon (UTC+1, sans heure d'été).
String? evenementLinkyDuJour([DateTime? maintenant]) {
  final auGabon = (maintenant ?? DateTime.now()).toUtc().add(const Duration(hours: 1));
  return switch (auGabon.month) {
    11 => 'novembre-bleu',
    12 => 'noel',
    _ => null,
  };
}

String cheminLinky(ExpressionLinky expression, {DateTime? maintenant}) {
  final evenement = evenementLinkyDuJour(maintenant);
  return 'assets/images/linky/${evenement == null ? '' : '$evenement/'}${expression.fichier}';
}

class ImageLinky extends StatelessWidget {
  const ImageLinky(this.expression, {super.key, this.taille = 40, this.description});

  final ExpressionLinky expression;
  final double taille;
  final String? description;

  @override
  Widget build(BuildContext context) => Image.asset(
        cheminLinky(expression),
        width: taille,
        height: taille,
        gaplessPlayback: true,
        semanticLabel: description,
        excludeFromSemantics: description == null,
      );
}
