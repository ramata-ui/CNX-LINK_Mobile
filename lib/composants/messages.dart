import 'package:flutter/material.dart';

import '../noyau/theme/couleurs.dart';

// Petit message en bas de l'écran (« Demande envoyée », erreur réseau…).
void afficherMessage(BuildContext context, String texte, {bool erreur = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(texte),
      backgroundColor: erreur ? CouleursCnx.erreur : CouleursCnx.texte,
    ));
}

// Bandeau d'erreur dans un formulaire, au-dessus du bouton d'envoi.
class BandeauErreur extends StatelessWidget {
  const BandeauErreur(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3F2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFECDCA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, size: 18, color: CouleursCnx.erreur),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(fontSize: 13, color: CouleursCnx.erreur))),
        ],
      ),
    );
  }
}
