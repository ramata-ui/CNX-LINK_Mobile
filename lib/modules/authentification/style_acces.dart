import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../composants/marque_landing.dart';
import '../../noyau/navigation/routes.dart';
import '../pages_legales/depot_pages_legales.dart';

// Style des écrans d'accès (connexion, mot de passe oublié, demande d'accès,
// double authentification), comme la page de connexion de la nouvelle landing
// vue sur téléphone (LoginScreen, cadre-mot-de-passe) : bandeau vert profond
// avec le logo CNX 4.0 clair, puis le formulaire sur fond blanc, police Outfit,
// libellés en petites capitales au-dessus des champs, bouton vert plein.

// Page d'accès : bandeau de marque, contenu centré et défilant, bouton retour facultatif.
class EcranAcces extends StatelessWidget {
  const EcranAcces({super.key, required this.carte, this.surRetour, this.sousCarte, this.bandeau});

  final Widget carte;

  // Texte affiché sous le formulaire.
  final Widget? sousCarte;

  // Accroche affichée dans le bandeau vert, sous le logo (voir TexteBandeau).
  final Widget? bandeau;
  final VoidCallback? surRetour;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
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
                    _Bandeau(surRetour: surRetour, accroche: bandeau),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            20,
                            28,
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

// Bandeau vert du site sous 1024 px : fond de marque et logo CNX 4.0 clair.
class _Bandeau extends StatelessWidget {
  const _Bandeau({this.surRetour, this.accroche});

  final VoidCallback? surRetour;
  final Widget? accroche;

  @override
  Widget build(BuildContext context) {
    // Le dégradé se pose sur le vert profond (une BoxDecoration ignore sa couleur quand elle a un dégradé).
    return ColoredBox(
      color: CouleursMarque.vertProfond,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.7, -1),
            radius: 1.4,
            colors: [Color(0xBF1D7852), Color(0x001D7852)],
            stops: [0, 0.62],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (surRetour != null) ...[
                    _BoutonRetour(surAppui: surRetour!),
                    const SizedBox(width: 14),
                  ],
                  Image.asset(
                    'assets/images/logo_cnx_4_0_clair.png',
                    height: 36,
                    semanticLabel: 'CNX 4.0',
                  ),
                ],
              ),
              if (accroche != null) ...[const SizedBox(height: 22), accroche!],
            ],
          ),
        ),
      ),
    );
  }
}

// Accroche du panneau vert de la page de connexion : titre blanc et paragraphe clair.
class TexteBandeau extends StatelessWidget {
  const TexteBandeau({super.key, required this.titre, required this.texte});

  final String titre;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titre,
          style: styleOutfit(
            taille: 26,
            graisse: 700,
            couleur: Colors.white,
            hauteur: 1.1,
            espacement: -0.4,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          texte,
          style: styleOutfit(graisse: 300, couleur: const Color(0xCCFFFFFF), hauteur: 1.6),
        ),
      ],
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

// Logo CNX Link, titre et phrase d'explication en haut du formulaire.
class EnteteCarteAcces extends StatelessWidget {
  const EnteteCarteAcces({super.key, this.texte, this.titre});

  final String? titre;
  final String? texte;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Image.asset(
            'assets/images/logo_cnx_link_v3.png',
            height: 44,
            semanticLabel: 'CNX Link',
          ),
        ),
        if (titre != null) ...[
          const SizedBox(height: 22),
          Text(
            titre!,
            textAlign: TextAlign.center,
            style: styleOutfit(
              taille: 28,
              graisse: 900,
              couleur: CouleursMarque.encre,
              hauteur: 1.1,
              espacement: -0.28,
            ),
          ),
        ],
        if (texte != null) ...[
          const SizedBox(height: 8),
          Text(
            texte!,
            textAlign: TextAlign.center,
            style: styleOutfit(taille: 14, couleur: CouleursMarque.ardoise, hauteur: 1.55),
          ),
        ],
      ],
    );
  }
}

class _BoutonRetour extends StatelessWidget {
  const _BoutonRetour({required this.surAppui});

  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Retour',
      onPressed: surAppui,
      style: IconButton.styleFrom(
        side: const BorderSide(color: Color(0x99FFFFFF), width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        fixedSize: const Size(40, 40),
        minimumSize: const Size(40, 40),
      ),
      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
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

// Séparateur « OU ».
class SeparateurOu extends StatelessWidget {
  const SeparateurOu({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: CouleursMarque.trait)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'OU',
            style: styleOutfit(
              taille: 12.5,
              graisse: 600,
              couleur: CouleursMarque.ardoise,
              espacement: 1,
            ),
          ),
        ),
        const Expanded(child: Divider(color: CouleursMarque.trait)),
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
