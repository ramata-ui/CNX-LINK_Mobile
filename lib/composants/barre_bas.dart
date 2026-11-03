import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../noyau/navigation/routes.dart';
import '../noyau/theme/couleurs.dart';

// Barre de navigation du bas (maquette « Composant · Barre du bas ») :
// cinq onglets, avec le bouton Accueil surélevé au centre.
class BarreBas extends StatelessWidget {
  const BarreBas({super.key, required this.cheminActuel});

  // Chemin de la page affichée, pour colorer l'onglet actif.
  final String cheminActuel;

  static const _onglets = [
    (chemin: Routes.pipeline, libelle: 'Pipeline', icone: Icons.work_outline_rounded),
    (chemin: Routes.rendezVous, libelle: 'RDV', icone: Icons.calendar_today_outlined),
    (chemin: Routes.tableauDeBord, libelle: 'Accueil', icone: Icons.home_outlined),
    (chemin: Routes.documents, libelle: 'Documents', icone: Icons.description_outlined),
    (chemin: Routes.profil, libelle: 'Profil', icone: Icons.person_outline_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Color(0x14111928), blurRadius: 24, offset: Offset(0, -6))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final onglet in _onglets)
                Expanded(
                  child: onglet.chemin == Routes.tableauDeBord
                      ? _OngletCentral(libelle: onglet.libelle, icone: onglet.icone, actif: _estActif(onglet.chemin))
                      : _Onglet(libelle: onglet.libelle, icone: onglet.icone, actif: _estActif(onglet.chemin), chemin: onglet.chemin),
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool _estActif(String chemin) => cheminActuel == chemin || cheminActuel.startsWith('$chemin/');
}

class _Onglet extends StatelessWidget {
  const _Onglet({required this.libelle, required this.icone, required this.actif, required this.chemin});

  final String libelle;
  final IconData icone;
  final bool actif;
  final String chemin;

  @override
  Widget build(BuildContext context) {
    final couleur = actif ? CouleursCnx.primaire : CouleursCnx.texteSecondaire;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.go(chemin),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: actif ? CouleursCnx.primaireClair : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icone, size: 22, color: couleur),
          ),
          const SizedBox(height: 4),
          _Libelle(libelle, couleur: couleur, poids: FontWeight.w600),
        ],
      ),
    );
  }
}

// Bouton Accueil : le carré vert déborde au-dessus de la barre, mais il occupe
// la même hauteur que les autres icônes pour que les cinq libellés restent alignés.
class _OngletCentral extends StatelessWidget {
  const _OngletCentral({required this.libelle, required this.icone, required this.actif});

  final String libelle;
  final IconData icone;
  final bool actif;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.go(Routes.tableauDeBord),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 40,
            child: OverflowBox(
              maxHeight: 52,
              alignment: Alignment.bottomCenter,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: CouleursCnx.primaire,
                  borderRadius: BorderRadius.circular(17),
                  boxShadow: const [BoxShadow(color: Color(0x52099955), blurRadius: 18, offset: Offset(0, 8))],
                ),
                child: Icon(icone, size: 24, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 4),
          _Libelle(
            libelle,
            couleur: actif ? CouleursCnx.primaire : CouleursCnx.texteSecondaire,
            poids: FontWeight.w700,
          ),
        ],
      ),
    );
  }
}

// Libellé sur une seule ligne, réduit si la police du téléphone est agrandie.
class _Libelle extends StatelessWidget {
  const _Libelle(this.texte, {required this.couleur, required this.poids});

  final String texte;
  final Color couleur;
  final FontWeight poids;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        texte,
        maxLines: 1,
        softWrap: false,
        style: TextStyle(fontSize: 11, fontWeight: poids, color: couleur),
      ),
    );
  }
}
