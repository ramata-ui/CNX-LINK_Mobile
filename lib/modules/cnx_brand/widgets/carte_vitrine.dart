import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../modeles_cnx_brand.dart';
import 'vignette_brand.dart';

// Carte de la vitrine « Mis en avant » : grande vignette, nom et catégorie.
class CarteVitrine extends StatelessWidget {
  const CarteVitrine({
    super.key,
    required this.document,
    required this.estNouveau,
    required this.surAppui,
  });

  final DocumentBrand document;
  final bool estNouveau;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CouleursCnx.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: CouleursCnx.bordure),
      ),
      child: InkWell(
        onTap: surAppui,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Vignette(document: document, estNouveau: estNouveau),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.nom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: CouleursCnx.texte,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [?document.categorie?.nom, tailleBrand(document.taille)].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: CouleursCnx.texteSecondaire, fontSize: 12),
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
