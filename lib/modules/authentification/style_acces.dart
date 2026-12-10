import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../composants/linky.dart';
import '../../composants/marque_landing.dart';
import '../../noyau/navigation/routes.dart';
import '../pages_legales/depot_pages_legales.dart';
import 'widgets/entete_acces.dart';

export 'widgets/bouton_acces.dart';
export 'widgets/champ_acces.dart';

// Style des écrans d'accès (connexion, mot de passe oublié, demande d'accès,
// double authentification) : fond blanc, Linky en haut sur son ellipse, puis un
// gros titre à gauche et le formulaire, police Outfit. Le vert reste pour les
// accents : focus, liens et bouton.

// Page d'accès : en-tête avec Linky, contenu défilant, bouton retour facultatif.
class EcranAcces extends StatelessWidget {
  const EcranAcces({
    super.key,
    required this.carte,
    this.linky = ExpressionLinky.coucou,
    this.animation,
    this.surRetour,
    this.sousCarte,
    this.avecNom = false,
  });

  final Widget carte;
  final ExpressionLinky linky;

  // Animation de la présentation à montrer à la place de `linky` (connexion).
  final String? animation;

  // Texte affiché sous le formulaire.
  final Widget? sousCarte;

  // Logo et nom « CNX Link » en haut à gauche (page de connexion).
  final bool avecNom;
  final VoidCallback? surRetour;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Theme(
        data: theme.copyWith(
          textTheme: theme.textTheme.apply(fontFamily: 'Outfit'),
          colorScheme: theme.colorScheme.copyWith(primary: CouleursMarque.vertCnx),
          textSelectionTheme: const TextSelectionThemeData(cursorColor: CouleursMarque.vertCnx),
        ),
        child: Scaffold(
          backgroundColor: Colors.white,
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EnteteAcces(
                  linky: linky,
                  animation: animation,
                  surRetour: surRetour,
                  avecNom: avecNom,
                ),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        4,
                        24,
                        28 + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          carte,
                          if (sousCarte != null) ...[const SizedBox(height: 22), sousCarte!],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Contenu du formulaire, posé directement sur le fond blanc.
class CarteAcces extends StatelessWidget {
  const CarteAcces({super.key, required this.enfants});

  final List<Widget> enfants;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: enfants);
  }
}

// Gros titre (à gauche, ou centré), puis la phrase d'explication en gris.
class EnteteCarteAcces extends StatelessWidget {
  const EnteteCarteAcces({super.key, required this.titre, this.texte, this.centre = false});

  final String titre;
  final String? texte;

  // Titre et texte centrés (connexion).
  final bool centre;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          titre,
          textAlign: centre ? TextAlign.center : TextAlign.start,
          style: styleOutfit(
            taille: 30,
            graisse: 700,
            couleur: CouleursMarque.encre,
            hauteur: 1.15,
            espacement: -0.4,
          ),
        ),
        if (texte != null) ...[
          const SizedBox(height: 10),
          Text(
            texte!,
            textAlign: centre ? TextAlign.center : TextAlign.start,
            style: styleOutfit(couleur: CouleursMarque.ardoise, hauteur: 1.5),
          ),
        ],
      ],
    );
  }
}

// Petit texte gris d'information dans le formulaire.
class TexteDiscretAcces extends StatelessWidget {
  const TexteDiscretAcces(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Text(
      texte,
      style: styleOutfit(taille: 13, couleur: CouleursMarque.ardoise, hauteur: 1.5),
    );
  }
}

// Texte d'information affiché sous le formulaire.
class TexteSousCarte extends StatelessWidget {
  const TexteSousCarte(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Text(
      texte,
      textAlign: TextAlign.center,
      style: styleOutfit(taille: 13, couleur: CouleursMarque.ardoise, hauteur: 1.6),
    );
  }
}

// Mention légale en bas du formulaire, comme sur le site web : les deux liens
// ouvrent les pages légales publiques (GET /legal-pages/{slug}). `avant` : phrase
// placée devant (« Chaque demande d'accès est validée… » sur la connexion).
class MentionLegale extends StatefulWidget {
  const MentionLegale({super.key, this.avant});

  final String? avant;

  @override
  State<MentionLegale> createState() => _MentionLegaleState();
}

class _MentionLegaleState extends State<MentionLegale> {
  late final _termes = TapGestureRecognizer()
    ..onTap = () => context.push(Routes.versPageLegale(SlugsLegaux.termes));
  late final _confidentialite = TapGestureRecognizer()
    ..onTap = () => context.push(Routes.versPageLegale(SlugsLegaux.confidentialite));

  @override
  void dispose() {
    _termes.dispose();
    _confidentialite.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lien = styleOutfit(taille: 12.5, graisse: 600, couleur: CouleursMarque.vertCnx);
    return Text.rich(
      TextSpan(
        style: styleOutfit(taille: 12.5, couleur: CouleursMarque.ardoise, hauteur: 1.5),
        children: [
          if (widget.avant != null) TextSpan(text: '${widget.avant} '),
          const TextSpan(text: 'En continuant, vous acceptez nos '),
          TextSpan(text: 'Termes et services', style: lien, recognizer: _termes),
          const TextSpan(text: ' et notre '),
          TextSpan(text: 'Politique de confidentialité', style: lien, recognizer: _confidentialite),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
