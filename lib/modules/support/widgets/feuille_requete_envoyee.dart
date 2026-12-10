import 'package:flutter/material.dart';

import '../../../composants/linky.dart';
import '../../../noyau/theme/couleurs.dart';

// Requête envoyée (maquette « 17d ») : Linky lève le pouce, un court texte,
// « Voir la requête » et « Retour aux requêtes ». Renvoie vrai pour « Voir la requête ».
Future<bool?> afficherRequeteEnvoyee(BuildContext context) => showModalBottomSheet<bool>(
  context: context,
  isDismissible: false,
  enableDrag: false,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (contexte) => const _FeuilleRequeteEnvoyee(),
);

class _FeuilleRequeteEnvoyee extends StatelessWidget {
  const _FeuilleRequeteEnvoyee();

  @override
  Widget build(BuildContext context) {
    void fermer(bool voir) => Navigator.of(context).pop(voir);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Fermer',
                onPressed: () => fermer(false),
                style: IconButton.styleFrom(backgroundColor: const Color(0xFFF4F6F5)),
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ),
            Container(
              width: 120,
              height: 120,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: CouleursCnx.primaireClair,
                shape: BoxShape.circle,
              ),
              child: const ImageLinky(
                ExpressionLinky.content,
                taille: 100,
                description: 'Linky lève le pouce',
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Requête envoyée !',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              "L'équipe CNX la reçoit tout de suite. Vous suivrez les réponses dans l'onglet « Soumises ».",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.5, color: CouleursCnx.texteSecondaire),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: () => fermer(true),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1D7852),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                child: const Text('Voir la requête'),
              ),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => fermer(false),
              style: TextButton.styleFrom(foregroundColor: CouleursCnx.texteSecondaire),
              child: const Text(
                'Retour aux requêtes',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
