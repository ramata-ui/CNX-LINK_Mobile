import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

enum ChoixMenuNotifications { toutMarquerLu, basculerNonLues }

// Feuille du bas du modèle : un bloc d'actions, puis « Annuler » séparé.
class FeuilleMenuNotifications extends StatelessWidget {
  const FeuilleMenuNotifications({
    super.key,
    required this.nonLuesSeulement,
    required this.nonLues,
  });

  final bool nonLuesSeulement;
  final int nonLues;

  @override
  Widget build(BuildContext context) {
    Widget action(
      String libelle, {
      ChoixMenuNotifications? choix,
      Color couleur = CouleursCnx.texte,
      bool gras = false,
    }) => InkWell(
      onTap: () => Navigator.of(context).pop(choix),
      child: SizedBox(
        height: 54,
        child: Center(
          child: Text(
            libelle,
            style: TextStyle(
              fontSize: gras ? 16 : 15,
              fontWeight: gras ? FontWeight.w600 : FontWeight.w500,
              color: couleur,
            ),
          ),
        ),
      ),
    );

    final bloc = BoxDecoration(color: CouleursCnx.surface, borderRadius: BorderRadius.circular(16));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: bloc,
              child: Material(
                color: Colors.transparent,
                child: Column(
                  children: [
                    if (nonLues > 0) ...[
                      action(
                        'Tout marquer comme lu',
                        choix: ChoixMenuNotifications.toutMarquerLu,
                        couleur: CouleursCnx.primaire,
                      ),
                      const Divider(height: 1, thickness: 1, color: Color(0xFFEEF0F2)),
                    ],
                    action(
                      nonLuesSeulement
                          ? 'Afficher toutes les notifications'
                          : 'Afficher les non lues seulement',
                      choix: ChoixMenuNotifications.basculerNonLues,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: bloc,
              child: Material(color: Colors.transparent, child: action('Annuler', gras: true)),
            ),
          ],
        ),
      ),
    );
  }
}
