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
      height: 180,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: documents.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, rang) {
          final document = documents[rang];
          return SizedBox(
            width: documents.length == 1
                ? MediaQuery.sizeOf(context).width - 32
                : (rang == 0 ? 300 : 240),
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
