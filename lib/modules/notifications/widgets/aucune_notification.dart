import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';

// État vide du modèle : cloche dans un halo, pastille « 0 », texte et bouton.
class AucuneNotification extends StatelessWidget {
  const AucuneNotification({super.key, required this.filtreActif, required this.nonLuesSeulement});

  final bool filtreActif;
  final bool nonLuesSeulement;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 70, 32, 20),
      child: Column(
        children: [
          SizedBox(
            width: 130,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 110,
                  height: 110,
                  decoration: const BoxDecoration(color: Color(0xFFF1F6F3), shape: BoxShape.circle),
                ),
                const Icon(Icons.notifications_rounded, size: 62, color: Color(0xFFA9D8C1)),
                Positioned(
                  top: 14,
                  right: 18,
                  child: Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: CouleursCnx.pastille,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Text(
                      '0',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            nonLuesSeulement ? 'Vous avez tout lu' : 'Aucune notification à afficher',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: CouleursCnx.primaire,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            filtreActif
                ? 'Aucune notification ne correspond à ce filtre.'
                : "Vous n'avez aucune notification pour le moment. Nous vous préviendrons dès qu'il se passe quelque chose !",
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13.5, height: 1.5, color: CouleursCnx.texteSecondaire),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => context.go(Routes.tableauDeBord),
            style: FilledButton.styleFrom(
              backgroundColor: CouleursCnx.primaire,
              minimumSize: const Size(150, 44),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Explorer', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
