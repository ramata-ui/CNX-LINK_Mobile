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
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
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
          Text(libelle, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: couleur)),
        ],
      ),
    );
  }
}

class _OngletCentral extends StatelessWidget {
  const _OngletCentral({required this.libelle, required this.icone, required this.actif});

  final String libelle;
  final IconData icone;
  final bool actif;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go(Routes.tableauDeBord),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.translate(
            offset: const Offset(0, -12),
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
          Transform.translate(
            offset: const Offset(0, -8),
            child: Text(
              libelle,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: actif ? CouleursCnx.primaire : CouleursCnx.texteSecondaire,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
