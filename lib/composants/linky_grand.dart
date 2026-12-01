import 'package:flutter/material.dart';

import 'linky.dart';

// Linky affiché en grand (écrans d'accès). Le GIF qui tape sur la
// tablette ne fait que 112 px et devient flou une fois agrandi : on montre à sa
// place la grande image nette du site web (public/avatar/singe_tablette.png).
// Les autres expressions restent animées.
class LinkyGrand extends StatelessWidget {
  const LinkyGrand(this.expression, {super.key, required this.taille});

  final ExpressionLinky expression;
  final double taille;

  static const _imagesNettes = {
    ExpressionLinky.ecrit: 'assets/images/linky/hd/tablette.png',
  };

  @override
  Widget build(BuildContext context) {
    final nette = _imagesNettes[expression];
    if (nette == null) return ImageLinky(expression, taille: taille);
    return ExcludeSemantics(
      child: Image.asset(
        nette,
        width: taille,
        height: taille,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );
  }
}
