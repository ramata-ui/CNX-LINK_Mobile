import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/navigation/routes.dart';
import 'depot_authentification.dart';
import 'style_sombre.dart';
import 'validations.dart';

// Mot de passe oublié, dans le style sombre de la connexion : POST /forgot-password.
// Le lien reçu par e-mail ouvre la page de réinitialisation du site web.
class EcranMotDePasseOublie extends ConsumerStatefulWidget {
  const EcranMotDePasseOublie({super.key});

  @override
  ConsumerState<EcranMotDePasseOublie> createState() => _EcranMotDePasseOublieState();
}

class _EcranMotDePasseOublieState extends ConsumerState<EcranMotDePasseOublie> {
  final _formulaire = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _enCours = false;
  bool _envoye = false;
  String? _erreur;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    if (!_formulaire.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _enCours = true;
      _erreur = null;
    });

    final resultat = await ref.read(depotAuthentificationProvider).demanderReinitialisation(_email.text.trim());
    if (!mounted) return;
    setState(() {
      _enCours = false;
      switch (resultat) {
        case Succes():
          _envoye = true;
        case Echec(:final erreur):
          _erreur = erreur.message;
      }
    });
  }

  void _retourConnexion() => context.canPop() ? context.pop() : context.go(Routes.connexion);

  @override
  Widget build(BuildContext context) {
    return EcranSombre(
      enfant: LayoutBuilder(
        builder: (context, contraintes) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: contraintes.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  BoutonRetourSombre(surAppui: _retourConnexion),
                  const SizedBox(height: 8),
                  const LogoSombre(),
                  const Spacer(),
                  const SizedBox(height: 32),
                  ...(_envoye ? _confirmation() : _formulaireSaisie()),
                  const Spacer(),
                  const SizedBox(height: 24),
                  const MentionLegale(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _formulaireSaisie() => [
    const TitreSombre(
      titre: 'Mot de passe oublié',
      texte: 'Saisissez votre adresse e-mail. Nous vous enverrons un lien de réinitialisation.',
    ),
    const SizedBox(height: 28),
    Form(
      key: _formulaire,
      child: ChampSombre(
        indication: 'Adresse e-mail professionnelle',
        icone: Icons.mail_outline_rounded,
        controleur: _email,
        typeClavier: TextInputType.emailAddress,
        actionClavier: TextInputAction.send,
        autofill: const [AutofillHints.email],
        validation: validerEmail,
        surValidation: (_) => _envoyer(),
      ),
    ),
    const SizedBox(height: 20),
    if (_erreur != null) ...[BandeauErreur(_erreur!), const SizedBox(height: 14)],
    BoutonDegrade(libelle: 'Envoyer le lien', enChargement: _enCours, surAppui: _envoyer),
    const SizedBox(height: 22),
    const SeparateurOu(),
    const SizedBox(height: 22),
    BoutonContour(libelle: 'Retour à la connexion', surAppui: _retourConnexion),
  ];

  List<Widget> _confirmation() => [
    Center(
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: CouleursSombres.vert.withValues(alpha: 0.15),
          border: Border.all(color: CouleursSombres.vert.withValues(alpha: 0.5)),
        ),
        child: const Icon(Icons.mark_email_read_outlined, size: 32, color: CouleursSombres.vertClair),
      ),
    ),
    const SizedBox(height: 20),
    TitreSombre(
      titre: 'Vérifiez votre boîte mail',
      texte:
          'Si un compte existe pour ${_email.text.trim()}, vous allez recevoir un lien '
          'pour choisir un nouveau mot de passe. Pensez à regarder dans les courriers indésirables.',
    ),
    const SizedBox(height: 28),
    BoutonDegrade(libelle: 'Retour à la connexion', surAppui: _retourConnexion),
  ];
}
