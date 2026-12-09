import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'couleurs.dart';

// Thème global : police Inter, vert CNX et champs arrondis comme sur les maquettes.
abstract final class ThemeCnx {
  static const rayonChamp = 12.0;
  static const rayonCarte = 16.0;

  static ThemeData get clair {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: CouleursCnx.primaire,
        primary: CouleursCnx.primaire,
        onPrimary: Colors.white,
        surface: CouleursCnx.surface,
        onSurface: CouleursCnx.texte,
        error: CouleursCnx.erreur,
      ),
      scaffoldBackgroundColor: CouleursCnx.fondEcran,
    );

    final textes = GoogleFonts.interTextTheme(
      base.textTheme,
    ).apply(bodyColor: CouleursCnx.texte, displayColor: CouleursCnx.texte);

    final bordureChamp = OutlineInputBorder(
      borderRadius: BorderRadius.circular(rayonChamp),
      borderSide: const BorderSide(color: CouleursCnx.bordure),
    );

    return base.copyWith(
      textTheme: textes,
      appBarTheme: const AppBarTheme(
        backgroundColor: CouleursCnx.surface,
        foregroundColor: CouleursCnx.texte,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CouleursCnx.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        hintStyle: const TextStyle(color: CouleursCnx.texteSecondaire, fontSize: 15),
        border: bordureChamp,
        enabledBorder: bordureChamp,
        focusedBorder: bordureChamp.copyWith(
          borderSide: const BorderSide(color: CouleursCnx.primaire, width: 1.5),
        ),
        errorBorder: bordureChamp.copyWith(borderSide: const BorderSide(color: CouleursCnx.erreur)),
        focusedErrorBorder: bordureChamp.copyWith(
          borderSide: const BorderSide(color: CouleursCnx.erreur, width: 1.5),
        ),
      ),
      // Barres de progression d'un seul tenant : sans l'espace ni le petit point
      // de fin que Material 3 ajoute par défaut (ils faisaient comme un « - » dans la barre).
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        trackGap: 0,
        stopIndicatorRadius: 0,
        stopIndicatorColor: Colors.transparent,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (etats) => etats.contains(WidgetState.selected) ? CouleursCnx.primaireVif : null,
        ),
      ),
      cardTheme: CardThemeData(
        color: CouleursCnx.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rayonCarte),
          side: const BorderSide(color: CouleursCnx.bordure),
        ),
      ),
      dividerTheme: const DividerThemeData(color: CouleursCnx.bordure, space: 1),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
