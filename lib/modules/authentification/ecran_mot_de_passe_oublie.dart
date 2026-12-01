import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/linky.dart';
import '../../composants/marque_landing.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/navigation/routes.dart';
import 'depot_authentification.dart';
import 'style_acces.dart';
import 'validations.dart';

// Mot de passe oublié, dans le style de la connexion : POST /forgot-password.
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

    final resultat = await ref
        .read(depotAuthentificationProvider)
        .demanderReinitialisation(_email.text.trim());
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
    return EcranAcces(
      linky: ExpressionLinky.reflechit,
      surRetour: _retourConnexion,
      carte: CarteAcces(enfants: _envoye ? _confirmation() : _formulaireSaisie()),
    );
  }

  List<Widget> _formulaireSaisie() => [
    const EnteteCarteAcces(
      titre: 'Mot de passe\noublié ?',
      texte: 'Saisissez votre adresse e-mail. Nous vous enverrons un lien de réinitialisation.',
    ),
    const SizedBox(height: 22),
    Form(
      key: _formulaire,
      child: ChampAcces(
        libelle: 'Adresse e-mail professionnelle',
        icone: Icons.mail_outline_rounded,
        controleur: _email,
        typeClavier: TextInputType.emailAddress,
        actionClavier: TextInputAction.send,
        autofill: const [AutofillHints.email],
        validation: validerEmail,
        surValidation: (_) => _envoyer(),
      ),
    ),
    const SizedBox(height: 18),
    if (_erreur != null) ...[BandeauErreur(_erreur!), const SizedBox(height: 12)],
    BoutonAcces(libelle: 'Envoyer le lien', enChargement: _enCours, surAppui: _envoyer),
    const SizedBox(height: 12),
    Center(
      child: TextButton(
        onPressed: _retourConnexion,
        style: TextButton.styleFrom(foregroundColor: CouleursMarque.vertCnx),
        child: Text('Retour à la connexion', style: styleOutfit(graisse: 600)),
      ),
    ),
  ];

  List<Widget> _confirmation() => [
    EnteteCarteAcces(
      titre: 'Vérifiez votre\nboîte mail',
      texte:
          'Si un compte existe pour ${_email.text.trim()}, vous allez recevoir un lien '
          'pour choisir un nouveau mot de passe. Pensez à regarder dans les courriers '
          'indésirables.',
    ),
    const SizedBox(height: 24),
    BoutonAcces(libelle: 'Retour à la connexion', surAppui: _retourConnexion),
  ];
}
