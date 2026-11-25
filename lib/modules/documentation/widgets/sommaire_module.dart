import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../contenu_documentation.dart';

// « Sur cette page » : un appui mène à l'article.
class SommaireModule extends StatelessWidget {
  const SommaireModule({super.key, required this.articles, required this.surChoix});

  final List<ArticleDocumentation> articles;
  final void Function(String idArticle) surChoix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EAED)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SUR CETTE PAGE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: Color(0xFF9AA3AF),
            ),
          ),
          const SizedBox(height: 4),
          for (final article in articles)
            InkWell(
              onTap: () => surChoix(article.id),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        article.titre,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: CouleursCnx.primaire,
                        ),
                      ),
                    ),
                    const Icon(Icons.south_rounded, size: 16, color: CouleursCnx.primaire),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
