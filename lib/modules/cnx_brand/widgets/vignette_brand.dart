import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../modeles_cnx_brand.dart';

// Vignette d'un document : miniature ou image, sinon l'icône de son type.
// Une vidéo porte un bouton lecture ; « Nouveau » et « En avant » en haut à gauche.
class Vignette extends StatelessWidget {
  const Vignette({super.key, required this.document, this.estNouveau = false});

  final DocumentBrand document;
  final bool estNouveau;

  @override
  Widget build(BuildContext context) {
    final adresse = document.vignette;
    final icone = Center(
      child: Icon(
        document.nature == NatureBrand.video
            ? Icons.movie_outlined
            : document.estPdf
            ? Icons.picture_as_pdf_outlined
            : Icons.insert_drive_file_outlined,
        size: 38,
        color: document.estPdf ? const Color(0xFFD14343) : const Color(0xFF8D97A5),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFFF2F4F6)),
        if (adresse == null)
          icone
        else
          Image.network(
            adresse,
            // Une image de marque est montrée entière ; une miniature remplit la carte.
            fit: document.miniature != null || document.nature == NatureBrand.video
                ? BoxFit.cover
                : BoxFit.contain,
            errorBuilder: (_, _, _) => icone,
            loadingBuilder: (_, enfant, progression) => progression == null
                ? enfant
                : const Center(
                    child: SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
          ),
        if (document.nature == NatureBrand.video && adresse != null)
          Center(
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(color: Color(0x99111928), shape: BoxShape.circle),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 24),
            ),
          ),
        if (estNouveau || document.enAvant)
          Positioned(
            top: 8,
            left: 8,
            child: Wrap(
              spacing: 6,
              children: [
                if (estNouveau)
                  const BadgeBrand(
                    libelle: 'Nouveau',
                    fond: CouleursCnx.primaire,
                    texte: Colors.white,
                  ),
                if (document.enAvant)
                  const BadgeBrand(
                    libelle: 'En avant',
                    fond: Color(0xFFFFF4E0),
                    texte: CouleursCnx.ambre,
                    icone: Icons.star_rounded,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class BadgeBrand extends StatelessWidget {
  const BadgeBrand({
    super.key,
    required this.libelle,
    required this.fond,
    required this.texte,
    this.icone,
  });

  final String libelle;
  final Color fond;
  final Color texte;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[Icon(icone, size: 11, color: texte), const SizedBox(width: 3)],
          Text(
            libelle,
            style: TextStyle(color: texte, fontSize: 10.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
