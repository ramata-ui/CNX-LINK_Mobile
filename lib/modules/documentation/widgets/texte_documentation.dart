import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../regles_documentation.dart';

// Texte de l'aide dont les libellés de l'interface (« Nouvelle requête »,
// « Soumettre »…) ressortent en gras, comme sur le site.
class TexteDocumentation extends StatelessWidget {
  const TexteDocumentation({super.key, required this.texte, required this.style});

  final String texte;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final morceaux = decouperLibelles(texte);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          for (final (index, morceau) in morceaux.indexed)
            index.isOdd
                ? TextSpan(
                    text: '« $morceau »',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: CouleursCnx.texte),
                  )
                : TextSpan(text: morceau),
        ],
      ),
    );
  }
}
