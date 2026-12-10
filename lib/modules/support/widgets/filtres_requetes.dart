import 'package:flutter/material.dart';

import '../../../composants/defilement.dart';
import '../../../noyau/theme/couleurs.dart';
import '../regles_support.dart';

// Onglets de la liste (maquette « 16 ») : pilules blanches, la choisie en vert
// plein, avec leur nombre (« Soumises · 4 »).
class OngletsRequetes extends StatelessWidget {
  const OngletsRequetes({
    super.key,
    required this.onglets,
    required this.actuel,
    required this.comptes,
    required this.surChoix,
  });

  final List<OngletRequetes> onglets;
  final OngletRequetes actuel;
  final Map<OngletRequetes, int> comptes;
  final ValueChanged<OngletRequetes> surChoix;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final onglet in onglets)
            ElementDefilant(
              constructeur: (reveler) {
                final actif = onglet == actuel;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Semantics(
                    selected: actif,
                    button: true,
                    child: Material(
                      color: actif ? CouleursCnx.primaire : CouleursCnx.surface,
                      shape: const StadiumBorder(),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () {
                          reveler();
                          surChoix(onglet);
                        },
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          child: Text(
                            '${onglet.libelle} · ${comptes[onglet] ?? 0}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: actif ? FontWeight.w600 : FontWeight.w500,
                              color: actif ? Colors.white : CouleursCnx.texte,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

// Bouton rond blanc « Filtrer par statut », avec un point vert quand un statut
// est choisi ; il ouvre la liste des statuts en bas de l'écran.
class BoutonFiltreStatut extends StatelessWidget {
  const BoutonFiltreStatut({super.key, required this.statut, required this.surChoix});

  final String? statut;
  final ValueChanged<String?> surChoix;

  Future<void> _ouvrir(BuildContext context) async {
    // Une valeur vide veut dire « Tous » (null ferme sans rien changer).
    final choix = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: CouleursCnx.surface,
      builder: (contexte) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Filtrer par statut',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            for (final (valeur, libelle) in [
              ('', 'Tous'),
              for (final s in ordreStatuts) (s, libelleStatut(s)),
            ])
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                title: Text(
                  libelle,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: (statut ?? '') == valeur ? FontWeight.w700 : FontWeight.w500,
                    color: (statut ?? '') == valeur ? CouleursCnx.primaire : CouleursCnx.texte,
                  ),
                ),
                trailing: (statut ?? '') == valeur
                    ? const Icon(Icons.check_rounded, color: CouleursCnx.primaire)
                    : null,
                onTap: () => Navigator.pop(contexte, valeur),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choix != null) surChoix(choix.isEmpty ? null : choix);
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: statut == null ? 'Filtrer par statut' : 'Statut : ${libelleStatut(statut!)}',
      child: Material(
        color: CouleursCnx.surface,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _ouvrir(context),
          child: SizedBox.square(
            dimension: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.tune_rounded, size: 21, color: CouleursCnx.texte),
                if (statut != null)
                  Positioned(
                    top: 11,
                    right: 11,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        color: CouleursCnx.primaire,
                        shape: BoxShape.circle,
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
}
