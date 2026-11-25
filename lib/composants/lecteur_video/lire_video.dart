import 'package:flutter/material.dart';

import '../../noyau/navigation/ouverture_liens.dart';
import 'ecran_lecteur_video.dart';

// Plateformes vidéo dont le fichier n'est pas accessible directement : leur
// page s'ouvre dans le navigateur intégré.
const _hebergeurs = ['youtube.com', 'youtu.be', 'vimeo.com', 'dailymotion.com'];

bool estVideoHebergee(Uri adresse) =>
    _hebergeurs.any((h) => adresse.host.toLowerCase().endsWith(h));

// Lit une vidéo sans quitter l'application.
Future<void> lireVideo(BuildContext context, {required String url, String? titre}) async {
  final adresse = Uri.tryParse(url.trim());
  if (adresse == null) return;
  if (estVideoHebergee(adresse)) {
    await ouvrirPageWeb(url);
    return;
  }
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => EcranLecteurVideo(adresse: adresse, titre: titre),
    ),
  );
}
