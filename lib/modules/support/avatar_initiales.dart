import 'package:flutter/material.dart';

import '../../noyau/format/format_cnx.dart';

// Avatar rond : la photo de profil par-dessus les initiales, qui restent visibles
// pendant le chargement ou si l'image ne vient pas. Couleur fixe pour une même
// personne (mêmes couleurs que la messagerie du site web).
class AvatarInitiales extends StatelessWidget {
  const AvatarInitiales({super.key, required this.nom, this.photo, this.taille = 46});

  final String nom;
  final String? photo;
  final double taille;

  static const _couleurs = [
    Color(0xFF077A44),
    Color(0xFF3B4BB8),
    Color(0xFFB4531F),
    Color(0xFF8E3B9E),
    Color(0xFF0E7490),
    Color(0xFFA3313D),
    Color(0xFF5B6B16),
  ];

  // Même calcul que couleurDe() du site web.
  static Color _couleur(String nom) {
    var somme = 0;
    for (final code in nom.codeUnits) {
      somme = (somme * 31 + code) & 0xFFFFFFFF;
    }
    return _couleurs[somme % _couleurs.length];
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: taille / 2,
      backgroundColor: _couleur(nom),
      foregroundImage: photo == null ? null : NetworkImage(photo!),
      onForegroundImageError: photo == null ? null : (_, _) {},
      child: Text(
        FormatCnx.initiales(nom),
        style: TextStyle(fontSize: taille * 0.33, fontWeight: FontWeight.w700, color: Colors.white),
      ),
    );
  }
}
