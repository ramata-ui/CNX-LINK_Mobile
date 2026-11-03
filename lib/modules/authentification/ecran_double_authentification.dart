import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/boutons.dart';
import '../../composants/champ_texte.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/session/session.dart';
import '../../noyau/theme/couleurs.dart';
import 'cadre_authentification.dart';
import 'depot_authentification.dart';
import 'modeles_authentification.dart';

// Deuxième étape de connexion pour un compte avec double authentification.
// Pas d'écran dans la maquette : il reprend le style de « Connexion », comme sur le site web.
class EcranDoubleAuthentification extends ConsumerStatefulWidget {
  const EcranDoubleAuthentification({super.key, required this.jetonTemporaire, required this.resterConnecte});

  final String jetonTemporaire;
  final bool resterConnecte;

  @override
  ConsumerState<EcranDoubleAuthentification> createState() => _EcranDoubleAuthentificationState();
}

class _EcranDoubleAuthentificationState extends ConsumerState<EcranDoubleAuthentification> {
  final _formulaire = GlobalKey<FormState>();
  final _code = TextEditingController();
  bool _codeRecuperation = false;
  bool _enCours = false;
  String? _erreur;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    if (!_formulaire.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _enCours = true;
      _erreur = null;
    });

    final saisie = _code.text.trim();
    final resultat = await ref.read(depotAuthentificationProvider).validerDoubleAuthentification(
          jetonTemporaire: widget.jetonTemporaire,
          code: _codeRecuperation ? null : saisie,
          codeRecuperation: _codeRecuperation ? saisie : null,
        );
    if (!mounted) return;

    switch (resultat) {
      case Succes(donnee: ConnexionReussie(:final jeton, :final jetonRenouvellement)):
        await ref.read(sessionProvider.notifier).ouvrir(
              jeton: jeton,
              jetonRenouvellement: jetonRenouvellement,
              resterConnecte: widget.resterConnecte,
            );
      case Succes():
        setState(() {
          _enCours = false;
          _erreur = 'Réponse inattendue du serveur. Reconnectez-vous.';
        });
      case Echec(:final erreur):
        setState(() {
          _enCours = false;
          _erreur = erreur.message;
        });
    }
  }

  void _changerMode() {
    setState(() {
      _codeRecuperation = !_codeRecuperation;
      _erreur = null;
      _code.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return CadreAuthentification(
      enfants: [
        const LogoCarte(),
        const SizedBox(height: 12),
        TitreCarte(
          titre: 'Vérification en deux étapes',
          texte: _codeRecuperation
              ? 'Saisissez un de vos codes de récupération.'
              : "Saisissez le code à 6 chiffres affiché dans votre application d'authentification.",
        ),
        const SizedBox(height: 18),
        Form(
          key: _formulaire,
          child: _codeRecuperation
              ? ChampTexte(
                  key: const ValueKey('recuperation'),
                  libelle: 'Code de récupération',
                  indication: 'xxxxxxxxxx-xxxxxxxxxx',
                  controleur: _code,
                  actionClavier: TextInputAction.done,
                  validation: (valeur) =>
                      valeur == null || valeur.trim().isEmpty ? 'Le code de récupération est obligatoire.' : null,
                  surValidation: (_) => _valider(),
                )
              : _ChampCode(controleur: _code, surValidation: _valider),
        ),
        const SizedBox(height: 16),
        if (_erreur != null) ...[BandeauErreur(_erreur!), const SizedBox(height: 12)],
        BoutonPrincipal(libelle: 'Valider', enChargement: _enCours, surAppui: _valider),
        const SizedBox(height: 4),
        TextButton(
          onPressed: _changerMode,
          style: TextButton.styleFrom(foregroundColor: CouleursCnx.primaire),
          child: Text(
            _codeRecuperation ? "Utiliser le code de l'application" : 'Utiliser un code de récupération',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        TextButton(
          onPressed: () => context.pop(),
          style: TextButton.styleFrom(foregroundColor: CouleursCnx.texteSecondaire),
          child: const Text('Retour à la connexion'),
        ),
      ],
    );
  }
}

// Champ du code à 6 chiffres, en gros caractères espacés.
class _ChampCode extends StatelessWidget {
  const _ChampCode({required this.controleur, required this.surValidation});

  final TextEditingController controleur;
  final VoidCallback surValidation;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: const ValueKey('code'),
      controller: controleur,
      autofocus: true,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      maxLength: 6,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: 12),
      decoration: const InputDecoration(hintText: '••••••', counterText: ''),
      validator: (valeur) => valeur == null || valeur.length != 6 ? 'Le code contient 6 chiffres.' : null,
      onFieldSubmitted: (_) => surValidation(),
    );
  }
}
