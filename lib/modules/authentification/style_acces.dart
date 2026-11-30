import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../composants/marque_landing.dart';
import '../../noyau/navigation/routes.dart';
import '../pages_legales/depot_pages_legales.dart';
import 'widgets/entete_acces.dart';

// Style des écrans d'accès (connexion, mot de passe oublié, demande d'accès,
// double authentification) : en-tête gris clair avec le symbole CNX dans un
// rond blanc, puis le formulaire centré sur fond blanc, police Outfit. Le vert
// reste pour les accents : focus, liens et bouton.

// Page d'accès : en-tête, contenu centré et défilant, bouton retour facultatif.
class EcranAcces extends StatelessWidget {
  const EcranAcces({
    super.key,
    required this.carte,
    this.surRetour,
    this.sousCarte,
    this.avecNom = false,
  });

  final Widget carte;

  // Texte affiché sous le formulaire.
  final Widget? sousCarte;

  // Nom « CNX Link » sous le symbole (page de connexion).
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
          body: LayoutBuilder(
            builder: (context, contraintes) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: contraintes.maxHeight),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    EnteteAcces(surRetour: surRetour, avecNom: avecNom),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            20,
                            26,
                            20,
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

// Titre et phrase d'explication, centrés en haut du formulaire.
class EnteteCarteAcces extends StatelessWidget {
  const EnteteCarteAcces({super.key, required this.titre, this.texte});

  final String titre;
  final String? texte;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          titre,
          textAlign: TextAlign.center,
          style: styleOutfit(
            taille: 20,
            graisse: 700,
            couleur: CouleursMarque.encre,
            hauteur: 1.15,
            espacement: -0.3,
          ),
        ),
        if (texte != null) ...[
          const SizedBox(height: 6),
          Text(
            texte!,
            textAlign: TextAlign.center,
            style: styleOutfit(taille: 14, couleur: CouleursMarque.ardoise, hauteur: 1.5),
          ),
        ],
      ],
    );
  }
}

// Libellé de champ : petites capitales ardoise, au-dessus du champ.
class LibelleChamp extends StatelessWidget {
  const LibelleChamp(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Text(
      texte.toUpperCase(),
      style: styleOutfit(
        taille: 11.5,
        graisse: 600,
        couleur: CouleursMarque.ardoise,
        espacement: 0.92,
      ),
    );
  }
}

// Libellé puis champ, comme sur la page de connexion du site.
class ChampAvecLibelle extends StatelessWidget {
  const ChampAvecLibelle({super.key, required this.libelle, required this.enfant});

  final String libelle;
  final Widget enfant;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [LibelleChamp(libelle), const SizedBox(height: 8), enfant],
    );
  }
}

OutlineInputBorder _bordure(Color couleur, double epaisseur) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(10),
  borderSide: BorderSide(color: couleur, width: epaisseur),
);

// Décoration du champ : bordure grise, verte au focus, rouge en erreur.
InputDecoration decorationAcces({String? indication, Widget? suffixe, String? erreur}) {
  return InputDecoration(
    hintText: indication,
    hintStyle: styleOutfit(taille: 15.5, couleur: CouleursMarque.indication),
    filled: true,
    fillColor: Colors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    suffixIcon: suffixe,
    errorText: erreur,
    errorMaxLines: 3,
    enabledBorder: _bordure(CouleursMarque.bordureChamp, 1.5),
    focusedBorder: _bordure(CouleursMarque.vertCnx, 2),
    errorBorder: _bordure(CouleursErreurAcces.erreur, 1.5),
    focusedErrorBorder: _bordure(CouleursErreurAcces.erreur, 2),
    errorStyle: styleOutfit(taille: 12.5, couleur: CouleursErreurAcces.erreur),
  );
}

abstract final class CouleursErreurAcces {
  static const erreur = Color(0xFFB42318);
}

// Champ avec son libellé au-dessus ; œil vert pour afficher le mot de passe.
class ChampAcces extends StatefulWidget {
  const ChampAcces({
    super.key,
    required this.libelle,
    required this.controleur,
    this.indication,
    this.motDePasse = false,
    this.typeClavier,
    this.actionClavier,
    this.autofill,
    this.validation,
    this.surValidation,
    this.erreur,
  });

  final String libelle;
  final TextEditingController controleur;
  final String? indication;
  final bool motDePasse;
  final TextInputType? typeClavier;
  final TextInputAction? actionClavier;
  final Iterable<String>? autofill;
  final FormFieldValidator<String>? validation;
  final ValueChanged<String>? surValidation;

  // Erreur renvoyée par le serveur pour ce champ.
  final String? erreur;

  @override
  State<ChampAcces> createState() => _ChampAccesState();
}

class _ChampAccesState extends State<ChampAcces> {
  bool _masque = true;

  @override
  Widget build(BuildContext context) {
    return ChampAvecLibelle(
      libelle: widget.libelle,
      enfant: TextFormField(
        controller: widget.controleur,
        obscureText: widget.motDePasse && _masque,
        keyboardType: widget.typeClavier,
        textInputAction: widget.actionClavier,
        autofillHints: widget.autofill,
        validator: widget.validation,
        onFieldSubmitted: widget.surValidation,
        cursorColor: CouleursMarque.vertCnx,
        style: styleOutfit(taille: 15.5, couleur: CouleursMarque.encre),
        decoration: decorationAcces(
          indication: widget.indication ?? (widget.motDePasse ? '••••••••' : null),
          erreur: widget.erreur,
          suffixe: widget.motDePasse
              ? IconButton(
                  tooltip: _masque ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
                  onPressed: () => setState(() => _masque = !_masque),
                  icon: Icon(
                    _masque ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    size: 20,
                    color: CouleursMarque.vertCnx,
                  ),
                )
              : null,
        ),
      ),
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
    final lien = styleOutfit(
      taille: 13,
      graisse: 600,
      couleur: CouleursMarque.ardoise,
    ).copyWith(decoration: TextDecoration.underline, decorationColor: CouleursMarque.ardoise);
    return Text.rich(
      TextSpan(
        style: styleOutfit(taille: 13, couleur: CouleursMarque.ardoise, hauteur: 1.6),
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
