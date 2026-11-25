import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../modules/visite_guidee/cible_visite.dart';

import '../noyau/navigation/routes.dart';
import '../noyau/theme/couleurs.dart';

// Barre de navigation du bas, à plat comme celle de Facebook : cinq icônes sans
// libellé, fine ligne grise au-dessus. L'onglet actif passe en icône pleine,
// dans la couleur principale ; les autres restent en contour gris.
class BarreBas extends StatelessWidget {
  const BarreBas({super.key, required this.cheminActuel});

  // Chemin de la page affichée, pour colorer l'onglet actif.
  final String cheminActuel;

  static const _onglets = [
    (
      chemin: Routes.pipeline,
      libelle: 'Pipeline',
      icone: Icons.work_outline_rounded,
      iconeActive: Icons.work_rounded,
    ),
    (
      chemin: Routes.rendezVous,
      libelle: 'Rendez-vous',
      icone: Icons.calendar_month_outlined,
      iconeActive: Icons.calendar_month_rounded,
    ),
    (
      chemin: Routes.tableauDeBord,
      libelle: 'Accueil',
      icone: Icons.home_outlined,
      iconeActive: Icons.home_rounded,
    ),
    (
      chemin: Routes.documents,
      libelle: 'Documents',
      icone: Icons.description_outlined,
      iconeActive: Icons.description_rounded,
    ),
    (
      chemin: Routes.profil,
      libelle: 'Profil',
      icone: Icons.account_circle_outlined,
      iconeActive: Icons.account_circle_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return CibleVisite(
      nom: 'barre-bas',
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: CouleursCnx.surface,
          border: Border(top: BorderSide(color: Color(0xFFE4E6EB))),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 56,
            child: Row(
              children: [
                for (final onglet in _onglets)
                  Expanded(
                    child: CibleVisite(
                      nom: 'onglet-${_idVisite[onglet.chemin]}',
                      child: _Onglet(
                        libelle: onglet.libelle,
                        icone: _estActif(onglet.chemin) ? onglet.iconeActive : onglet.icone,
                        actif: _estActif(onglet.chemin),
                        chemin: onglet.chemin,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Nom de la cible de chaque onglet pour la visite guidée.
  static const _idVisite = {
    Routes.tableauDeBord: 'accueil',
    Routes.pipeline: 'pipeline',
    Routes.rendezVous: 'rendez-vous',
    Routes.documents: 'documents',
    Routes.profil: 'profil',
  };

  bool _estActif(String chemin) => cheminActuel == chemin || cheminActuel.startsWith('$chemin/');
}

class _Onglet extends StatelessWidget {
  const _Onglet({
    required this.libelle,
    required this.icone,
    required this.actif,
    required this.chemin,
  });

  final String libelle;
  final IconData icone;
  final bool actif;
  final String chemin;

  @override
  Widget build(BuildContext context) {
    // Pas de libellé visible : l'info-bulle (appui long) et le lecteur d'écran le donnent.
    return Semantics(
      label: libelle,
      selected: actif,
      button: true,
      excludeSemantics: true,
      child: Tooltip(
        message: libelle,
        child: InkResponse(
          onTap: () => context.go(chemin),
          radius: 28,
          // Même case de 26 px pour les cinq icônes, actives ou non, pour qu'elles aient toutes la même taille.
          child: Center(
            child: SizedBox.square(
              dimension: 26,
              child: FittedBox(
                child: Icon(icone, color: actif ? CouleursCnx.primaire : const Color(0xFF1C1E21)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
