import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../modeles_cnx_brand.dart';
import 'vignette_brand.dart';

// Carte de la bibliothèque, en grille de deux (maquette « 20 · CNX Brand ») :
// vignette arrondie avec l'extension en bas à droite, nom, catégorie et poids.
class CarteDocument extends StatelessWidget {
  const CarteDocument({super.key, required this.document, required this.surAppui});

  final DocumentBrand document;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CouleursCnx.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: surAppui,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Vignette(document: document),
                      if (document.extension.isNotEmpty)
                        Positioned(right: 8, bottom: 8, child: _Extension(document.extension)),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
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
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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
      ),
    );
  }
}

class _Extension extends StatelessWidget {
  const _Extension(this.extension);

  final String extension;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        extension.toUpperCase(),
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: CouleursCnx.texte),
      ),
    );
  }
}
