import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';

// En-tête du modèle : chevron retour, titre à gauche, menu ⋮ à droite.
class EnteteNotifications extends StatelessWidget {
  const EnteteNotifications({super.key, required this.toutEnCours, required this.surMenu});

  final bool toutEnCours;
  final VoidCallback surMenu;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Retour',
              onPressed: () => context.canPop() ? context.pop() : context.go(Routes.tableauDeBord),
              icon: const Icon(Icons.chevron_left_rounded, size: 28, color: CouleursCnx.texte),
            ),
            const Expanded(
              child: Text(
                'Notifications',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: CouleursCnx.texte,
                ),
              ),
            ),
            if (toutEnCours)
              const SizedBox(
                width: 48,
                child: Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else
              IconButton(
                tooltip: 'Options',
                onPressed: surMenu,
                icon: const Icon(Icons.more_vert_rounded, color: CouleursCnx.texte),
              ),
          ],
        ),
      ),
    );
  }
}
