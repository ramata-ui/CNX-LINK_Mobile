import 'package:flutter/material.dart';

import '../../../noyau/navigation/ouverture_liens.dart';

// Vidéo illisible par le lecteur (format non pris en charge, lien expiré) :
// on propose de l'ouvrir dans le navigateur intégré, toujours dans l'application.
class ErreurVideo extends StatelessWidget {
  const ErreurVideo({super.key, required this.adresse});

  final Uri adresse;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.videocam_off_outlined, color: Colors.white70, size: 48),
            const SizedBox(height: 14),
            const Text(
              'Cette vidéo ne peut pas être lue ici.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () => ouvrirPageWeb(adresse.toString()),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white54),
              ),
              icon: const Icon(Icons.open_in_browser_rounded),
              label: const Text('Ouvrir dans le navigateur intégré'),
            ),
          ],
        ),
      ),
    );
  }
}
