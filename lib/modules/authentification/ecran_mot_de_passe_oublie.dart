import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/boutons.dart';
import '../../composants/champ_texte.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/theme/couleurs.dart';
import 'cadre_authentification.dart';
import 'depot_authentification.dart';
import 'validations.dart';

// Mot de passe oublié (maquette « Mot de passe oublié ») : POST /forgot-password.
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
    return CadreAuthentification(
      enfants: _envoye ? _confirmation() : _formulaireSaisie(),
    );
  }

  List<Widget> _formulaireSaisie() => [
        const LogoCarte(),
        const SizedBox(height: 12),
        const TitreCarte(
          titre: 'Mot de passe oublié',
          texte: 'Saisissez votre adresse e-mail. Nous vous enverrons un lien de réinitialisation.',
        ),
        const SizedBox(height: 18),
        Form(
          key: _formulaire,
          child: ChampTexte(
            libelle: 'Adresse e-mail professionnelle',
            indication: 'prenom.nom@entreprise.com',
            controleur: _email,
            typeClavier: TextInputType.emailAddress,
            actionClavier: TextInputAction.send,
            autofill: const [AutofillHints.email],
            validation: validerEmail,
            surValidation: (_) => _envoyer(),
          ),
        ),
        const SizedBox(height: 16),
        if (_erreur != null) ...[BandeauErreur(_erreur!), const SizedBox(height: 12)],
        BoutonPrincipal(libelle: 'Envoyer le lien', enChargement: _enCours, surAppui: _envoyer),
        const SizedBox(height: 8),
        BoutonSecondaire(libelle: 'Retour à la connexion', surAppui: _retourConnexion),
      ];

  List<Widget> _confirmation() => [
        const Center(
          child: CircleAvatar(
            radius: 30,
            backgroundColor: CouleursCnx.primaireClair,
            child: Icon(Icons.mark_email_read_outlined, size: 30, color: CouleursCnx.primaire),
          ),
        ),
        const SizedBox(height: 14),
        TitreCarte(
          titre: 'Vérifiez votre boîte mail',
          texte: 'Si un compte existe pour ${_email.text.trim()}, vous allez recevoir un lien '
              'pour choisir un nouveau mot de passe. Pensez à regarder dans les courriers indésirables.',
        ),
        const SizedBox(height: 20),
        BoutonPrincipal(libelle: 'Retour à la connexion', surAppui: _retourConnexion),
      ];
}
