import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../contenu_documentation.dart';
import 'texte_documentation.dart';

// Article : titre, résumé, puis ses points en frise numérotée.
class SectionArticle extends StatelessWidget {
  const SectionArticle({super.key, required this.article});

  final ArticleDocumentation article;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EAED)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            article.titre,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: CouleursCnx.texte,
            ),
          ),
          const SizedBox(height: 6),
          TexteDocumentation(
            texte: article.resume,
            style: const TextStyle(fontSize: 13.5, height: 1.5, color: CouleursCnx.texteSecondaire),
          ),
          const SizedBox(height: 14),
          for (final (index, etape) in article.etapes.indexed)
            PointArticle(
              numero: index + 1,
              etape: etape,
              dernier: index == article.etapes.length - 1,
            ),
        ],
      ),
    );
  }
}

class PointArticle extends StatelessWidget {
  const PointArticle({super.key, required this.numero, required this.etape, required this.dernier});

  final int numero;
  final EtapeDocumentation etape;
  final bool dernier;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Pastille numérotée et trait vertical qui relie les points.
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: CouleursCnx.primaireClair,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$numero',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: CouleursCnx.primaire,
                    ),
                  ),
                ),
                if (!dernier)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: const Color(0xFFE1EEE7),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3, bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    etape.titre,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: CouleursCnx.texte,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TexteDocumentation(
                    texte: etape.texte,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.55,
                      color: CouleursCnx.texteCorps,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
