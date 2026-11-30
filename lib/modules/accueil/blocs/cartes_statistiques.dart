import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';
import '../donnees_tableau_de_bord.dart';

// Grille 2 × 2 des cartes de statistiques (requêtes, documents, annonces, projets).
// Cartes blanches douces ; « Projets en cours » est mise en avant sur fond vert pâle.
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
                child: _Carte(
                  carte: carte,
                  icone: _icones[carte.module]!,
                  enAvant: carte.module == 'projets',
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Carte extends StatelessWidget {
  const _Carte({required this.carte, required this.icone, required this.enAvant});

  final CarteStatistique carte;
  final IconData icone;
  final bool enAvant;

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
        boxShadow: enAvant
            ? null
            : const [BoxShadow(color: Color(0x0A111928), blurRadius: 14, offset: Offset(0, 4))],
      ),
      child: Material(
        color: enAvant ? CouleursCnx.primaireClair : CouleursCnx.surface,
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
                    _Pictogramme(icone: icone, couleur: carte.couleur, surBlanc: enAvant),
                    const Spacer(),
                    const _Fleche(),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 34,
                  child: Text(
                    carte.libelle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.3,
                      color: CouleursCnx.texteSecondaire,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  FormatCnx.nombre(carte.valeur),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    color: enAvant ? CouleursCnx.primaire : CouleursCnx.texte,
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

// Icône du module dans un carré arrondi teinté de sa couleur (blanc sur la carte mise en avant).
class _Pictogramme extends StatelessWidget {
  const _Pictogramme({required this.icone, required this.couleur, required this.surBlanc});

  final IconData icone;
  final Color couleur;
  final bool surBlanc;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: surBlanc ? CouleursCnx.surface : couleur.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icone, size: 19, color: couleur),
    );
  }
}

// Petite flèche ↗ : la carte ouvre le module.
class _Fleche extends StatelessWidget {
  const _Fleche();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: const BoxDecoration(color: CouleursCnx.fondBoutonRond, shape: BoxShape.circle),
      child: const Icon(Icons.arrow_outward_rounded, size: 15, color: CouleursCnx.texteSecondaire),
    );
  }
}
