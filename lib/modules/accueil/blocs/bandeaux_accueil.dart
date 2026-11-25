import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';

// Rappel « Profil complété à 33 % », que l'on peut fermer jusqu'au prochain lancement.
class AlerteProfil extends StatefulWidget {
  const AlerteProfil({super.key, required this.pourcentage});

  final int pourcentage;

  @override
  State<AlerteProfil> createState() => _AlerteProfilState();
}

class _AlerteProfilState extends State<AlerteProfil> {
  static bool _fermee = false;

  @override
  Widget build(BuildContext context) {
    if (_fermee || widget.pourcentage >= 100) return const SizedBox.shrink();
    final pourcentage = widget.pourcentage.clamp(0, 100);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 12),
      decoration: BoxDecoration(
        color: CouleursCnx.primaireClair,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCFE9DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Profil complété à $pourcentage %',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: "Fermer l'alerte",
                icon: const Icon(Icons.close_rounded, size: 20, color: Color(0xFF4B5563)),
                onPressed: () => setState(() => _fermee = true),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: pourcentage / 100,
                minHeight: 6,
                backgroundColor: const Color(0xFFDCEFE5),
                color: pourcentage < 50 ? CouleursCnx.erreur : CouleursCnx.primaireVif,
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Deux boutons côte à côte, même largeur et même hauteur.
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => context.push(Routes.mesInformations),
                    icon: const Icon(Icons.person_outline_rounded, size: 18),
                    label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Compléter')),
                    style: FilledButton.styleFrom(
                      backgroundColor: CouleursCnx.primaire,
                      minimumSize: const Size.fromHeight(44),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(Routes.securite),
                    icon: const Icon(Icons.notifications_none_rounded, size: 18),
                    label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Notifications')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CouleursCnx.texte,
                      backgroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(44),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      side: const BorderSide(color: CouleursCnx.bordure),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
