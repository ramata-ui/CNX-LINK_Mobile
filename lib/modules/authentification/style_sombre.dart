import 'package:flutter/material.dart';

// Style sombre des écrans d'accès (connexion, mot de passe oublié, demande
// d'accès) : fond nuit de la page d'accueil du site web avec sa grille discrète
// et son halo vert, champs translucides, bouton vert en dégradé.

abstract final class CouleursSombres {
  static const fond = Color(0xFF111928);
  static const vert = Color(0xFF099955);
  static const vertClair = Color(0xFF34C982);
  static const texteDiscret = Color(0xFF94A3B8);
  static const texteClair = Color(0xFFCBD5E1);
  static const texteBas = Color(0xFF6B7280);
  static const champ = Color(0x0FFFFFFF);
  static const bordureChamp = Color(0x1FFFFFFF);
  static const erreur = Color(0xFFF87171);
  static const texteErreur = Color(0xFFFCA5A5);
}

// Page sombre : fond nuit et contenu défilant.
class EcranSombre extends StatelessWidget {
  const EcranSombre({super.key, required this.enfant});

  final Widget enfant;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CouleursSombres.fond,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const FondNuit(),
          SafeArea(child: enfant),
        ],
      ),
    );
  }
}

// Fond nuit du site web : grille très discrète et halo vert en haut.
class FondNuit extends StatelessWidget {
  const FondNuit({super.key});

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

// Symbole CNX et « CNX Link » en blanc.
class LogoSombre extends StatelessWidget {
  const LogoSombre({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset('assets/images/logo_icone.png', width: 34, height: 34),
        const SizedBox(width: 10),
        const Text(
          'CNX Link',
          style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

// Grand titre blanc et phrase d'explication.
class TitreSombre extends StatelessWidget {
  const TitreSombre({super.key, required this.titre, required this.texte});

  final String titre;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          titre,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          texte,
          textAlign: TextAlign.center,
          style: const TextStyle(color: CouleursSombres.texteDiscret, fontSize: 14, height: 1.45),
        ),
      ],
    );
  }
}

// Bouton rond « retour » en haut à gauche.
class BoutonRetourSombre extends StatelessWidget {
  const BoutonRetourSombre({super.key, required this.surAppui});

  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IconButton(
        tooltip: 'Retour',
        onPressed: surAppui,
        style: IconButton.styleFrom(
          backgroundColor: CouleursSombres.champ,
          side: const BorderSide(color: CouleursSombres.bordureChamp),
          fixedSize: const Size(44, 44),
        ),
        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
      ),
    );
  }
}

OutlineInputBorder _bordure(Color couleur, [double epaisseur = 1]) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(14),
  borderSide: BorderSide(color: couleur, width: epaisseur),
);

InputDecoration decorationSombre({String? indication, IconData? icone, Widget? suffixe, String? erreur}) => InputDecoration(
  hintText: indication,
  hintStyle: const TextStyle(color: Color(0xFF8D97A5), fontSize: 15),
  filled: true,
  fillColor: CouleursSombres.champ,
  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
  prefixIcon: icone == null ? null : Icon(icone, size: 20, color: CouleursSombres.texteDiscret),
  suffixIcon: suffixe,
  errorText: erreur,
  errorMaxLines: 3,
  enabledBorder: _bordure(CouleursSombres.bordureChamp),
  focusedBorder: _bordure(CouleursSombres.vert, 1.5),
  errorBorder: _bordure(CouleursSombres.erreur),
  focusedErrorBorder: _bordure(CouleursSombres.erreur, 1.5),
  errorStyle: const TextStyle(color: CouleursSombres.texteErreur, fontSize: 12),
);

// Libellé clair au-dessus d'un champ sombre.
class LibelleSombre extends StatelessWidget {
  const LibelleSombre(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Text(
        texte,
        style: const TextStyle(color: CouleursSombres.texteClair, fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// Champ sombre translucide ; bordure verte au focus, comme sur le site web.
class ChampSombre extends StatefulWidget {
  const ChampSombre({
    super.key,
    required this.indication,
    required this.controleur,
    this.libelle,
    this.icone,
    this.motDePasse = false,
    this.typeClavier,
    this.actionClavier,
    this.autofill,
    this.validation,
    this.surValidation,
    this.erreur,
  });

  final String indication;
  final TextEditingController controleur;
  final String? libelle;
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
  State<ChampSombre> createState() => _ChampSombreState();
}

class _ChampSombreState extends State<ChampSombre> {
  bool _masque = true;

  @override
  Widget build(BuildContext context) {
    final champ = TextFormField(
      controller: widget.controleur,
      obscureText: widget.motDePasse && _masque,
      keyboardType: widget.typeClavier,
      textInputAction: widget.actionClavier,
      autofillHints: widget.autofill,
      validator: widget.validation,
      onFieldSubmitted: widget.surValidation,
      cursorColor: CouleursSombres.vertClair,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: decorationSombre(
        indication: widget.indication,
        icone: widget.icone,
        erreur: widget.erreur,
        suffixe: widget.motDePasse
            ? IconButton(
                tooltip: _masque ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
                onPressed: () => setState(() => _masque = !_masque),
                icon: Icon(
                  _masque ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 20,
                  color: CouleursSombres.texteDiscret,
                ),
              )
            : null,
      ),
    );
    if (widget.libelle == null) return champ;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [LibelleSombre(widget.libelle!), champ]);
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
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(colors: [CouleursSombres.vert, CouleursSombres.vertClair]),
          boxShadow: const [BoxShadow(color: Color(0x55099955), blurRadius: 22, offset: Offset(0, 8))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: enChargement ? null : surAppui,
            child: SizedBox(
              height: 54,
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

// Bouton secondaire translucide à contour clair.
class BoutonContour extends StatelessWidget {
  const BoutonContour({super.key, required this.libelle, required this.surAppui});

  final String libelle;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: surAppui,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: CouleursSombres.champ,
          side: const BorderSide(color: CouleursSombres.bordureChamp),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
        Expanded(child: Divider(color: CouleursSombres.bordureChamp)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'OU',
            style: TextStyle(color: CouleursSombres.texteBas, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1),
          ),
        ),
        Expanded(child: Divider(color: CouleursSombres.bordureChamp)),
      ],
    );
  }
}

// Mention légale en bas des écrans d'accès, comme sous la carte de connexion du site web.
class MentionLegale extends StatelessWidget {
  const MentionLegale({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text(
      'En continuant, vous acceptez nos Termes et services et notre Politique de confidentialité.',
      textAlign: TextAlign.center,
      style: TextStyle(color: CouleursSombres.texteBas, fontSize: 11.5, height: 1.45),
    );
  }
}
