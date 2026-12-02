import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

class TitreSection extends StatelessWidget {
  const TitreSection(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) => Text(
    texte,
    style: const TextStyle(color: CouleursCnx.texte, fontSize: 18, fontWeight: FontWeight.w700),
  );
}
