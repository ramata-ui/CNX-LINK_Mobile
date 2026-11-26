import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';
import '../donnees_tableau_de_bord.dart';

// Grille 2 × 2 des cartes de statistiques (requêtes, documents, annonces, projets).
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
    // Le noir de la carte « Projets » sert aussi pour le chiffre ; le vert des annonces est foncé pour rester lisible.
    final couleurChiffre = carte.module == 'annonces' ? CouleursCnx.primaire : carte.couleur;

    return Material(
      color: CouleursCnx.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFEDEFF2)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _ouvrir(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: carte.couleur,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icone, size: 20, color: Colors.white),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 36,
                child: Text(
                  carte.libelle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: CouleursCnx.texteSecondaire,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                FormatCnx.nombre(carte.valeur),
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: couleurChiffre),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
