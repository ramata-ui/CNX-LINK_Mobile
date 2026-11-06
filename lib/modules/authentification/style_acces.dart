import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../noyau/navigation/routes.dart';
import '../pages_legales/depot_pages_legales.dart';

// Style des écrans d'accès (connexion, mot de passe oublié, demande d'accès),
// comme la page de connexion du site web : fond nuit avec sa grille discrète et
// son halo vert, carte blanche au centre, champs à libellé flottant (le libellé
// est dans le champ et monte sur la bordure à la saisie), bouton vert.

abstract final class CouleursAcces {
  static const fond = Color(0xFF111928);
  static const vert = Color(0xFF099955);
  static const vertFonce = Color(0xFF077A44);
  static const vertClair = Color(0xFF34C982);
  static const texte = Color(0xFF111928);
  static const libelle = Color(0xFF354155);
  static const texteGris = Color(0xFF6B7280);
  static const texteDoux = Color(0xFF8D97A5);
  static const texteTresDoux = Color(0xFFB4B4B4);
  static const bordureChamp = Color(0xFFE5E7EB);
  static const fondChamp = Color(0xFFF7F8FA);
  static const bordureBouton = Color(0xFFD8DCE1);
  static const trait = Color(0xFFE8EAED);
  static const erreur = Color(0xFFB42318);
}

// Page d'accès : fond nuit, contenu centré et défilant, bouton retour facultatif.
class EcranAcces extends StatelessWidget {
  const EcranAcces({super.key, required this.carte, this.surRetour, this.sousCarte});

  final Widget carte;

  // Texte clair affiché sous la carte, sur le fond nuit.
  final Widget? sousCarte;
  final VoidCallback? surRetour;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CouleursAcces.fond,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _FondNuit(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, contraintes) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: contraintes.maxHeight - 36),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (surRetour != null) ...[_BoutonRetour(surAppui: surRetour!), const SizedBox(height: 16)],
                      carte,
                      if (sousCarte != null) ...[const SizedBox(height: 22), sousCarte!],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Carte blanche du formulaire, avec l'ombre de la carte de connexion du site web.
class CarteAcces extends StatelessWidget {
  const CarteAcces({super.key, required this.enfants});

  final List<Widget> enfants;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 60, offset: Offset(0, 24))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: enfants),
    );
  }
}

// Logo CNX Link, titre et phrase d'explication en haut de la carte.
class EnteteCarteAcces extends StatelessWidget {
  const EnteteCarteAcces({super.key, required this.texte, this.titre});

  final String? titre;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: Image.asset('assets/images/logo_horizontal.png', height: 40)),
        if (titre != null) ...[
          const SizedBox(height: 18),
          Text(
            titre!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: CouleursAcces.texte, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.3),
          ),
        ],
        const SizedBox(height: 6),
        Text(
          texte,
          textAlign: TextAlign.center,
          style: const TextStyle(color: CouleursAcces.texteGris, fontSize: 14, height: 1.45),
        ),
      ],
    );
  }
}

class _FondNuit extends StatelessWidget {
  const _FondNuit();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _Grille()),
        Positioned(
          top: -220,
          left: -120,
          right: -120,
          height: 560,
          child: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(colors: [Color(0x52099955), Color(0x00099955)], stops: [0, 0.65]),
            ),
          ),
        ),
      ],
    );
  }
}

class _Grille extends CustomPainter {
  @override
  void paint(Canvas canvas, Size taille) {
    final trait = Paint()
      ..color = const Color(0x08FFFFFF)
      ..strokeWidth = 1;
    const pas = 40.0;
    for (var x = 0.0; x < taille.width; x += pas) {
      canvas.drawLine(Offset(x, 0), Offset(x, taille.height), trait);
    }
    for (var y = 0.0; y < taille.height; y += pas) {
      canvas.drawLine(Offset(0, y), Offset(taille.width, y), trait);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter ancien) => false;
}

class _BoutonRetour extends StatelessWidget {
  const _BoutonRetour({required this.surAppui});

  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IconButton(
        tooltip: 'Retour',
        onPressed: surAppui,
        style: IconButton.styleFrom(
          backgroundColor: const Color(0x14FFFFFF),
          side: const BorderSide(color: Color(0x1FFFFFFF)),
          fixedSize: const Size(44, 44),
        ),
        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
      ),
    );
  }
}

OutlineInputBorder _bordure(Color couleur, [double epaisseur = 1.5]) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(12),
  borderSide: BorderSide(color: couleur, width: epaisseur),
);

// Décoration à libellé flottant : vert au focus, rouge en erreur, comme sur le site web.
InputDecoration decorationAcces({required String libelle, String? indication, IconData? icone, Widget? suffixe, String? erreur}) {
  return InputDecoration(
    labelText: libelle,
    hintText: indication,
    floatingLabelBehavior: FloatingLabelBehavior.auto,
    labelStyle: const TextStyle(color: CouleursAcces.texteDoux, fontSize: 14.5),
    floatingLabelStyle: WidgetStateTextStyle.resolveWith((etats) {
      final couleur = etats.contains(WidgetState.error)
          ? CouleursAcces.erreur
          : etats.contains(WidgetState.focused)
          ? CouleursAcces.vert
          : CouleursAcces.libelle;
      return TextStyle(color: couleur, fontSize: 14, fontWeight: FontWeight.w600);
    }),
    hintStyle: const TextStyle(color: CouleursAcces.texteTresDoux, fontSize: 14.5),
    filled: true,
    // Gris très clair au repos, blanc pendant la saisie : le champ actif ressort.
    fillColor: WidgetStateColor.resolveWith((etats) => etats.contains(WidgetState.focused) ? Colors.white : CouleursAcces.fondChamp),
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    prefixIcon: icone == null ? null : Padding(padding: const EdgeInsets.only(left: 4), child: Icon(icone, size: 20)),
    prefixIconColor: WidgetStateColor.resolveWith(
      (etats) => etats.contains(WidgetState.focused) ? CouleursAcces.vert : CouleursAcces.texteDoux,
    ),
    suffixIcon: suffixe,
    errorText: erreur,
    errorMaxLines: 3,
    enabledBorder: _bordure(CouleursAcces.bordureChamp, 1),
    focusedBorder: _bordure(CouleursAcces.vert, 1.6),
    errorBorder: _bordure(CouleursAcces.erreur, 1),
    focusedErrorBorder: _bordure(CouleursAcces.erreur, 1.6),
    errorStyle: const TextStyle(color: CouleursAcces.erreur, fontSize: 12),
  );
}

// Champ à libellé flottant ; l'indication apparaît une fois le libellé monté.
class ChampAcces extends StatefulWidget {
  const ChampAcces({
    super.key,
    required this.libelle,
    required this.controleur,
    this.indication,
    this.icone,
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
  final IconData? icone;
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
    return TextFormField(
      controller: widget.controleur,
      obscureText: widget.motDePasse && _masque,
      keyboardType: widget.typeClavier,
      textInputAction: widget.actionClavier,
      autofillHints: widget.autofill,
      validator: widget.validation,
      onFieldSubmitted: widget.surValidation,
      cursorColor: CouleursAcces.vert,
      style: const TextStyle(color: CouleursAcces.texte, fontSize: 15),
      decoration: decorationAcces(
        libelle: widget.libelle,
        indication: widget.indication,
        icone: widget.icone,
        erreur: widget.erreur,
        suffixe: widget.motDePasse
            ? IconButton(
                tooltip: _masque ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
                onPressed: () => setState(() => _masque = !_masque),
                icon: Icon(_masque ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20, color: CouleursAcces.texteDoux),
              )
            : null,
      ),
    );
  }
}

// Bouton principal vert en dégradé, avec indicateur de chargement.
class BoutonDegrade extends StatelessWidget {
  const BoutonDegrade({super.key, required this.libelle, required this.surAppui, this.enChargement = false});

  final String libelle;
  final bool enChargement;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enChargement ? 0.7 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(colors: [CouleursAcces.vertFonce, CouleursAcces.vert, CouleursAcces.vertClair]),
          boxShadow: const [BoxShadow(color: Color(0x40099955), blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: enChargement ? null : surAppui,
            child: SizedBox(
              height: 52,
              child: Center(
                child: enChargement
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : Text(
                        libelle,
                        style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w700),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Bouton secondaire à contour gris, comme « Demande d'accès » sur le site web.
class BoutonContour extends StatelessWidget {
  const BoutonContour({super.key, required this.libelle, required this.surAppui});

  final String libelle;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: OutlinedButton(
        onPressed: surAppui,
        style: OutlinedButton.styleFrom(
          foregroundColor: CouleursAcces.texte,
          side: const BorderSide(color: CouleursAcces.bordureBouton, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: Text(libelle),
      ),
    );
  }
}

// Séparateur « OU ».
class SeparateurOu extends StatelessWidget {
  const SeparateurOu({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: CouleursAcces.trait)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'OU',
            style: TextStyle(color: CouleursAcces.texteTresDoux, fontSize: 12.5, fontWeight: FontWeight.w600, letterSpacing: 1),
          ),
        ),
        Expanded(child: Divider(color: CouleursAcces.trait)),
      ],
    );
  }
}

// Petit texte gris d'information dans la carte.
class TexteDiscretAcces extends StatelessWidget {
  const TexteDiscretAcces(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Text(texte, style: const TextStyle(color: CouleursAcces.texteDoux, fontSize: 13, height: 1.5));
  }
}

// Texte d'information affiché sous la carte, sur le fond nuit.
class TexteSousCarte extends StatelessWidget {
  const TexteSousCarte(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        texte,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Color(0xFF9AA3B2), fontSize: 12.5, height: 1.55),
      ),
    );
  }
}

// Mention légale en bas de la carte, comme sur le site web : les deux liens
// ouvrent les pages légales publiques (GET /legal-pages/{slug}).
class MentionLegale extends StatefulWidget {
  const MentionLegale({super.key});

  @override
  State<MentionLegale> createState() => _MentionLegaleState();
}

class _MentionLegaleState extends State<MentionLegale> {
  late final _termes = TapGestureRecognizer()..onTap = () => context.push(Routes.versPageLegale(SlugsLegaux.termes));
  late final _confidentialite = TapGestureRecognizer()..onTap = () => context.push(Routes.versPageLegale(SlugsLegaux.confidentialite));

  @override
  void dispose() {
    _termes.dispose();
    _confidentialite.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const lien = TextStyle(
      color: CouleursAcces.vert,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: CouleursAcces.vert,
    );
    return Text.rich(
      TextSpan(
        style: const TextStyle(color: CouleursAcces.texteDoux, fontSize: 12, height: 1.5),
        children: [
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
