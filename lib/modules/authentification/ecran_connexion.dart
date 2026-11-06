import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/session.dart';
import 'depot_authentification.dart';
import 'modeles_authentification.dart';
import 'validations.dart';

// Écran de connexion, sur le fond nuit de la page d'accueil du site web (grille
// discrète et halo vert) : logo, accroche, champs sombres, « Rester connecté »,
// « Mot de passe oublié ? », bouton vert, « Demande d'accès » et mention légale,
// avec les textes de la carte de connexion du site web.
// Après POST /login : session ouverte (le routeur part vers le tableau de bord),
// ou passage à l'écran de double authentification.
class EcranConnexion extends ConsumerStatefulWidget {
  const EcranConnexion({super.key});

  @override
  ConsumerState<EcranConnexion> createState() => _EcranConnexionState();
}

abstract final class _Couleurs {
  static const fond = Color(0xFF111928);
  static const vert = Color(0xFF099955);
  static const vertClair = Color(0xFF34C982);
  static const texteDiscret = Color(0xFF94A3B8);
  static const champ = Color(0x0FFFFFFF);
  static const bordureChamp = Color(0x1FFFFFFF);
}

class _EcranConnexionState extends ConsumerState<EcranConnexion> {
  final _formulaire = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _resterConnecte = true;
  bool _enCours = false;
  String? _erreur;

  @override
  void dispose() {
    _email.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _seConnecter() async {
    if (!_formulaire.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _enCours = true;
      _erreur = null;
    });

    final resultat = await ref.read(depotAuthentificationProvider).connecter(
          email: _email.text.trim(),
          motDePasse: _motDePasse.text,
        );
    if (!mounted) return;

    switch (resultat) {
      case Succes(donnee: ConnexionReussie(:final jeton, :final jetonRenouvellement)):
        await ref.read(sessionProvider.notifier).ouvrir(
              jeton: jeton,
              jetonRenouvellement: jetonRenouvellement,
              resterConnecte: _resterConnecte,
            );
      case Succes(donnee: DoubleAuthentificationRequise(:final jetonTemporaire)):
        setState(() => _enCours = false);
        context.push(
          Routes.doubleAuthentification,
          extra: (jetonTemporaire: jetonTemporaire, resterConnecte: _resterConnecte),
        );
      case Echec(:final erreur):
        setState(() {
          _enCours = false;
          _erreur = erreur.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Couleurs.fond,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _FondNuit(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, contraintes) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: contraintes.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 28),
                        const _Logo(),
                        const Spacer(),
                        const SizedBox(height: 32),
                        const Text(
                          'Bienvenue !',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Accès réservé aux membres du réseau CNX 4.0.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _Couleurs.texteDiscret, fontSize: 14),
                        ),
                        const SizedBox(height: 28),
                        _formulaireConnexion(),
                        const SizedBox(height: 22),
                        const _Separateur(),
                        const SizedBox(height: 22),
                        _BoutonContour(libelle: "Demande d'accès", surAppui: () => context.push(Routes.demandeAcces)),
                        const SizedBox(height: 18),
                        const Text(
                          "Chaque demande d'accès est validée par CNX 4.0 avant l'ouverture de votre compte CNX LINK.",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _Couleurs.texteDiscret, fontSize: 12.5, height: 1.45),
                        ),
                        const Spacer(),
                        const SizedBox(height: 24),
                        const Text(
                          'En continuant, vous acceptez nos Termes et services et notre Politique de confidentialité.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF6B7280), fontSize: 11.5, height: 1.45),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formulaireConnexion() {
    return Form(
      key: _formulaire,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ChampSombre(
              indication: 'Adresse e-mail professionnelle',
              icone: Icons.mail_outline_rounded,
              controleur: _email,
              typeClavier: TextInputType.emailAddress,
              actionClavier: TextInputAction.next,
              autofill: const [AutofillHints.email],
              validation: validerEmail,
            ),
            const SizedBox(height: 14),
            _ChampSombre(
              indication: 'Mot de passe',
              icone: Icons.lock_outline_rounded,
              controleur: _motDePasse,
              motDePasse: true,
              actionClavier: TextInputAction.done,
              autofill: const [AutofillHints.password],
              validation: (valeur) => exigerTexte(valeur, 'Le mot de passe'),
              surValidation: (_) => _seConnecter(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => _resterConnecte = !_resterConnecte),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 32,
                          height: 32,
                          child: Checkbox(
                            value: _resterConnecte,
                            onChanged: (valeur) => setState(() => _resterConnecte = valeur ?? true),
                            activeColor: _Couleurs.vert,
                            side: const BorderSide(color: _Couleurs.texteDiscret, width: 1.5),
                          ),
                        ),
                        const Text('Rester connecté', style: TextStyle(fontSize: 13.5, color: Color(0xFFCBD5E1))),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => context.push(Routes.motDePasseOublie),
                  style: TextButton.styleFrom(foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 4)),
                  child: const Text('Mot de passe oublié ?', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_erreur != null) ...[BandeauErreur(_erreur!), const SizedBox(height: 14)],
            _BoutonDegrade(libelle: 'Se connecter', enChargement: _enCours, surAppui: _seConnecter),
          ],
        ),
      ),
    );
  }
}

// Fond nuit du site web : grille très discrète et halo vert en haut.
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

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset('assets/images/logo_icone.png', width: 34, height: 34),
        const SizedBox(width: 10),
        const Text('CNX Link', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

// Champ sombre translucide ; bordure verte au focus, comme sur le site web.
class _ChampSombre extends StatefulWidget {
  const _ChampSombre({
    required this.indication,
    required this.icone,
    required this.controleur,
    this.motDePasse = false,
    this.typeClavier,
    this.actionClavier,
    this.autofill,
    this.validation,
    this.surValidation,
  });

  final String indication;
  final IconData icone;
  final TextEditingController controleur;
  final bool motDePasse;
  final TextInputType? typeClavier;
  final TextInputAction? actionClavier;
  final Iterable<String>? autofill;
  final FormFieldValidator<String>? validation;
  final ValueChanged<String>? surValidation;

  @override
  State<_ChampSombre> createState() => _ChampSombreState();
}

class _ChampSombreState extends State<_ChampSombre> {
  bool _masque = true;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder bordure(Color couleur, [double epaisseur = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: couleur, width: epaisseur),
        );

    return TextFormField(
      controller: widget.controleur,
      obscureText: widget.motDePasse && _masque,
      keyboardType: widget.typeClavier,
      textInputAction: widget.actionClavier,
      autofillHints: widget.autofill,
      validator: widget.validation,
      onFieldSubmitted: widget.surValidation,
      cursorColor: _Couleurs.vertClair,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        hintText: widget.indication,
        hintStyle: const TextStyle(color: Color(0xFF8D97A5), fontSize: 15),
        filled: true,
        fillColor: _Couleurs.champ,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
        prefixIcon: Icon(widget.icone, size: 20, color: _Couleurs.texteDiscret),
        suffixIcon: widget.motDePasse
            ? IconButton(
                tooltip: _masque ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
                onPressed: () => setState(() => _masque = !_masque),
                icon: Icon(_masque ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20, color: _Couleurs.texteDiscret),
              )
            : null,
        enabledBorder: bordure(_Couleurs.bordureChamp),
        focusedBorder: bordure(_Couleurs.vert, 1.5),
        errorBorder: bordure(const Color(0xFFF87171)),
        focusedErrorBorder: bordure(const Color(0xFFF87171), 1.5),
        errorStyle: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 12),
      ),
    );
  }
}

class _BoutonDegrade extends StatelessWidget {
  const _BoutonDegrade({required this.libelle, required this.enChargement, required this.surAppui});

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
          gradient: const LinearGradient(colors: [_Couleurs.vert, _Couleurs.vertClair]),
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
                    : Text(libelle, style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BoutonContour extends StatelessWidget {
  const _BoutonContour({required this.libelle, required this.surAppui});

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
          backgroundColor: _Couleurs.champ,
          side: const BorderSide(color: _Couleurs.bordureChamp),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: Text(libelle),
      ),
    );
  }
}

class _Separateur extends StatelessWidget {
  const _Separateur();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: _Couleurs.bordureChamp)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text('OU', style: TextStyle(color: Color(0xFF6B7280), fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1)),
        ),
        Expanded(child: Divider(color: _Couleurs.bordureChamp)),
      ],
    );
  }
}
