import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

class MetaModule extends StatelessWidget {
  const MetaModule({super.key, required this.icone, required this.texte});

  final IconData icone;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 15, color: CouleursCnx.texteSecondaire),
        const SizedBox(width: 5),
        Text(texte, style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire)),
      ],
    );
  }
}
