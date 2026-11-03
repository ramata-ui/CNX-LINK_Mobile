import 'package:flutter/material.dart';

// Couleurs de CNX Link, relevées sur les maquettes validées et le site web.
abstract final class CouleursCnx {
  // Vert de la marque
  static const primaire = Color(0xFF077A44);
  static const primaireVif = Color(0xFF099955);
  static const primaireFonce = Color(0xFF0F4A36);
  static const primaireClair = Color(0xFFEEF8F3);

  // Textes
  static const texte = Color(0xFF111928);
  static const texteCorps = Color(0xFF374151);
  static const texteSecondaire = Color(0xFF6B7280);

  // Fonds et bordures
  static const fondEcran = Color(0xFFF7F8F9);
  static const surface = Color(0xFFFFFFFF);
  static const fondBoutonRond = Color(0xFFEEF0F3);
  static const bordure = Color(0xFFE5E7EB);

  // Fonds sombres (connexion et menu latéral)
  static const nuit = Color(0xFF0E1626);
  static const menu = Color(0xFF111928);
  static const texteMenu = Color(0xFFE2E8F0);
  static const titreSectionMenu = Color(0xFF94A3B8);

  // États
  static const erreur = Color(0xFFB42318);
  static const pastille = Color(0xFFDC2626);
  static const avertissement = Color(0xFFB54708);
  static const information = Color(0xFF3B4BB8);
  static const ambre = Color(0xFFB4531F);

  // Avatars
  static const fondAvatar = Color(0xFFE8EDFB);
  static const texteAvatar = Color(0xFF3949AB);
}
