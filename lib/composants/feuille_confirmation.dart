import 'package:flutter/material.dart';

import '../noyau/theme/couleurs.dart';
import 'linky.dart';

// Feuille de confirmation après un changement important (maquette « 31 ») :
// Linky qui lève le pouce dans un rond vert, un grand titre, un court texte,
// « Continuer » et une croix pour fermer. Remplace le petit message en bas.
Future<void> afficherConfirmation(
  BuildContext context, {
  required String titre,
  required String texte,
  String bouton = 'Continuer',
}) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: CouleursCnx.surface,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (contexte) => _FeuilleConfirmation(titre: titre, texte: texte, bouton: bouton),
);

class _FeuilleConfirmation extends StatelessWidget {
  const _FeuilleConfirmation({required this.titre, required this.texte, required this.bouton});

  final String titre;
  final String texte;
  final String bouton;

  @override
  Widget build(BuildContext context) {
    void fermer() => Navigator.of(context).pop();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Fermer',
                onPressed: fermer,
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
            Text(
              titre,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              texte,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, height: 1.5, color: CouleursCnx.texteSecondaire),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: fermer,
                style: FilledButton.styleFrom(
                  backgroundColor: CouleursCnx.primaire,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  bouton,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
