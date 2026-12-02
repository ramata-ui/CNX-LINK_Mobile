import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';
import '../donnees_tableau_de_bord.dart';

// Grille 2 × 2 des cartes de statistiques (requêtes, documents, annonces, projets).
// Cartes blanches à l'ombre douce : icône ronde et libellé, puis le chiffre.
class CartesStatistiques extends StatelessWidget {
  const CartesStatistiques({super.key, required this.cartes});

  final List<CarteStatistique> cartes;

  static const _icones = {
    'support': Icons.support_agent_rounded,
    'documents': Icons.description_outlined,
    'annonces': Icons.campaign_outlined,
    'projets': Icons.work_outline_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final largeur = (contraintes.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final carte in cartes)
              SizedBox(
                width: largeur,
                child: _Carte(carte: carte, icone: _icones[carte.module]!),
              ),
          ],
        );
      },
    );
  }
}

class _Carte extends StatelessWidget {
  const _Carte({required this.carte, required this.icone});

  final CarteStatistique carte;
  final IconData icone;

  // Les onglets de la barre du bas s'ouvrent avec go, les autres pages par-dessus.
  void _ouvrir(BuildContext context) {
    const onglets = {Routes.pipeline, Routes.documents, Routes.rendezVous, Routes.profil};
    // Le chemin peut porter un filtre (?etape=, ?onglet=) : on compare sans lui.
    onglets.contains(Uri.parse(carte.chemin).path)
        ? context.go(carte.chemin)
        : context.push(carte.chemin);
  }

  @override
  Widget build(BuildContext context) {
    final rayon = BorderRadius.circular(20);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: rayon,
        boxShadow: const [
          BoxShadow(color: Color(0x0D111928), blurRadius: 14, offset: Offset(0, 4)),
        ],
      ),
      child: Material(
        color: CouleursCnx.surface,
        borderRadius: rayon,
        child: InkWell(
          borderRadius: rayon,
          onTap: () => _ouvrir(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _Pictogramme(icone: icone, couleur: carte.couleur),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        carte.libelle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.25,
                          color: CouleursCnx.texte,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  FormatCnx.nombre(carte.valeur),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                    color: CouleursCnx.texte,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Icône du module dans un rond teinté de sa couleur.
class _Pictogramme extends StatelessWidget {
  const _Pictogramme({required this.icone, required this.couleur});

  final IconData icone;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(color: couleur.withValues(alpha: 0.1), shape: BoxShape.circle),
      child: Icon(icone, size: 19, color: couleur),
    );
  }
}
