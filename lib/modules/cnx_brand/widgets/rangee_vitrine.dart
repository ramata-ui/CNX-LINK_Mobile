import 'package:flutter/material.dart';

import '../modeles_cnx_brand.dart';
import 'carte_vitrine.dart';

// Rangée « Mis en avant », défilée à l'horizontale. Le premier document est
// le plus grand, comme la vitrine du site.
class RangeeVitrine extends StatelessWidget {
  const RangeeVitrine({
    super.key,
    required this.documents,
    required this.vus,
    required this.surAppui,
  });

  final List<DocumentBrand> documents;

  // Identifiants des documents déjà ouverts : les autres portent « Nouveau ».
  final Set<int> vus;
  final ValueChanged<DocumentBrand> surAppui;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 214,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: documents.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, rang) {
          final document = documents[rang];
          return SizedBox(
            width: rang == 0 ? 290 : 220,
            child: CarteVitrine(
              document: document,
              estNouveau: !vus.contains(document.id),
              surAppui: () => surAppui(document),
            ),
          );
        },
      ),
    );
  }
}
