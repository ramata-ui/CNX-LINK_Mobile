import 'package:flutter/material.dart';

import '../modeles_cnx_brand.dart';
import 'vignette_brand.dart';

// Carte de la vitrine « En avant » (maquette « 20 · CNX Brand ») : la vignette
// remplit la carte arrondie, le nom et la catégorie sont posés dessus en blanc,
// sur un dégradé sombre pour rester lisibles.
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
    final details = [
      ?document.categorie?.nom,
      if (document.extension.isNotEmpty) document.extension.toUpperCase(),
      tailleBrand(document.taille),
    ].join(' · ');
    return Material(
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        onTap: surAppui,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Vignette(document: document, estNouveau: estNouveau),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.45, 1],
                    colors: [Color(0x00000000), Color(0xB3111928)],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xD9FFFFFF), fontSize: 12.5),
                  ),
                  Text(
                    document.nom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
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
