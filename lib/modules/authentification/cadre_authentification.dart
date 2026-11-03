import 'package:flutter/material.dart';

import '../../noyau/theme/couleurs.dart';

// Fond sombre et carte blanche communs aux écrans de connexion,
// double authentification et mot de passe oublié (maquettes « Connexion » et « Mot de passe oublié »).
class CadreAuthentification extends StatelessWidget {
  const CadreAuthentification({super.key, required this.enfants, this.entete});

  final List<Widget> enfants;

  // Texte affiché au-dessus de la carte, sur le fond sombre.
  final Widget? entete;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CouleursCnx.nuit,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, contraintes) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: contraintes.maxHeight - 48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (entete != null) ...[
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: entete),
                    const SizedBox(height: 24),
                  ],
                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
                    decoration: BoxDecoration(color: CouleursCnx.surface, borderRadius: BorderRadius.circular(24)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: enfants),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Logo CNX Link centré en haut de la carte.
class LogoCarte extends StatelessWidget {
  const LogoCarte({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(child: Image.asset('assets/images/logo_horizontal.png', height: 56));
  }
}

// Titre et texte d'explication sous le logo.
class TitreCarte extends StatelessWidget {
  const TitreCarte({super.key, required this.titre, required this.texte});

  final String titre;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(titre, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(
          texte,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, height: 1.4, color: CouleursCnx.texteSecondaire),
        ),
      ],
    );
  }
}
