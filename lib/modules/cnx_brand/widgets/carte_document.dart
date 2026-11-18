import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../modeles_cnx_brand.dart';
import 'vignette_brand.dart';

// Carte de la bibliothèque : vignette carrée, nom, catégorie, poids et auteur.
class CarteDocument extends StatelessWidget {
  const CarteDocument({super.key, required this.document, required this.surAppui});

  final DocumentBrand document;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CouleursCnx.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: CouleursCnx.bordure),
      ),
      child: InkWell(
        onTap: surAppui,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Vignette(document: document),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.nom,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: CouleursCnx.texte,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  if (document.categorie != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      document.categorie!.nom,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CouleursCnx.primaire,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    [tailleBrand(document.taille), ?document.auteur].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFF8D97A5), fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
