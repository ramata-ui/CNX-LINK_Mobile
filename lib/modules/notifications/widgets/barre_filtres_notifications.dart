import 'package:flutter/material.dart';

import '../modeles_notifications.dart';
import 'pastille_filtre.dart';

// Filtres sous l'en-tête : « Non lues », un séparateur, puis les catégories.
class BarreFiltresNotifications extends StatelessWidget {
  const BarreFiltresNotifications({
    super.key,
    required this.nonLuesSeulement,
    required this.nonLues,
    required this.categorie,
    required this.surNonLues,
    required this.surCategorie,
  });

  final bool nonLuesSeulement;
  final int nonLues;

  // null : toutes les catégories.
  final CategorieNotification? categorie;
  final VoidCallback surNonLues;
  final ValueChanged<CategorieNotification?> surCategorie;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          PastilleFiltre(
            libelle: nonLues > 0 ? 'Non lues · $nonLues' : 'Non lues',
            choisie: nonLuesSeulement,
            surAppui: surNonLues,
          ),
          const _Separateur(),
          PastilleFiltre(
            libelle: 'Toutes',
            choisie: categorie == null,
            surAppui: () => surCategorie(null),
          ),
          for (final valeur in CategorieNotification.values)
            PastilleFiltre(
              libelle: valeur.libelle,
              choisie: categorie == valeur,
              surAppui: () => surCategorie(valeur),
            ),
        ],
      ),
    );
  }
}

class _Separateur extends StatelessWidget {
  const _Separateur();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: const EdgeInsets.fromLTRB(4, 8, 10, 8),
      color: const Color(0xFFE2E5E9),
    );
  }
}
