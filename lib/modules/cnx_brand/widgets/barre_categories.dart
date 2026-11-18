import 'package:flutter/material.dart';

import '../modeles_cnx_brand.dart';
import 'pastille_categorie.dart';

// Catégories de la bibliothèque en pastilles défilantes, « Toutes » en tête.
class BarreCategories extends StatelessWidget {
  const BarreCategories({
    super.key,
    required this.categories,
    required this.idChoisi,
    required this.surChoix,
  });

  final List<CategorieBrand> categories;

  // null : « Toutes ».
  final int? idChoisi;
  final ValueChanged<int?> surChoix;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          PastilleCategorie(
            libelle: 'Toutes',
            actif: idChoisi == null,
            surAppui: () => surChoix(null),
          ),
          for (final categorie in categories) ...[
            const SizedBox(width: 8),
            PastilleCategorie(
              libelle: categorie.nom,
              actif: idChoisi == categorie.id,
              surAppui: () => surChoix(categorie.id),
            ),
          ],
        ],
      ),
    );
  }
}
