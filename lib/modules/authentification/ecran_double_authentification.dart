import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/marque_landing.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/session/session.dart';
import 'depot_authentification.dart';
import 'modeles_authentification.dart';
import 'style_acces.dart';

// Deuxième étape de connexion pour un compte avec double authentification.
// Même cadre que la connexion (bandeau vert, formulaire sur fond blanc), mêmes textes que le site web.
class EcranDoubleAuthentification extends ConsumerStatefulWidget {
  const EcranDoubleAuthentification({
    super.key,
    required this.jetonTemporaire,
    required this.resterConnecte,
  });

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

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    if (!_formulaire.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _enCours = true);

    final saisie = _code.text.trim();
    final resultat = await ref
        .read(depotAuthentificationProvider)
        .validerDoubleAuthentification(
          jetonTemporaire: widget.jetonTemporaire,
          code: _codeRecuperation ? null : saisie,
          codeRecuperation: _codeRecuperation ? saisie : null,
        );
    if (!mounted) return;

    switch (resultat) {
      case Succes(donnee: ConnexionReussie(:final jeton, :final jetonRenouvellement)):
        afficherMessage(context, 'Connexion réussie');
        await ref
            .read(sessionProvider.notifier)
            .ouvrir(
              jeton: jeton,
              jetonRenouvellement: jetonRenouvellement,
              resterConnecte: widget.resterConnecte,
            );
      case Succes():
        setState(() => _enCours = false);
        afficherMessage(context, 'Réponse inattendue du serveur. Reconnectez-vous.', erreur: true);
      // Comme le site web : l'échec s'affiche en toast, avec Linky « oups ».
      case Echec(:final erreur):
        setState(() => _enCours = false);
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  void _changerMode() {
    setState(() {
      _codeRecuperation = !_codeRecuperation;
      _code.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return EcranAcces(
      surRetour: () => context.pop(),
      carte: CarteAcces(
        enfants: [
          EnteteCarteAcces(
            titre: 'Vérification en deux étapes',
            texte: _codeRecuperation
                ? 'Saisissez un de vos codes de récupération (à usage unique).'
                : "Ouvrez votre application d'authentification et saisissez le code à 6 chiffres.",
          ),
          const SizedBox(height: 24),
          Form(
            key: _formulaire,
            child: _codeRecuperation
                ? ChampAcces(
                    key: const ValueKey('recuperation'),
                    libelle: 'Code de récupération',
                    controleur: _code,
                    actionClavier: TextInputAction.done,
                    validation: (valeur) => valeur == null || valeur.trim().isEmpty
                        ? 'Le code de récupération est obligatoire.'
                        : null,
                    surValidation: (_) => _valider(),
                  )
                : _ChampCode(controleur: _code, surValidation: _valider),
          ),
          const SizedBox(height: 18),
          BoutonMarque(libelle: 'Vérifier', enChargement: _enCours, surAppui: _valider),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(
                onPressed: _changerMode,
                style: TextButton.styleFrom(
                  foregroundColor: CouleursMarque.vertCnx,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                child: Text(
                  _codeRecuperation
                      ? "Utiliser le code de l'application"
                      : 'Utiliser un code de récupération',
                  style: styleOutfit(taille: 14, graisse: 600),
                ),
              ),
              TextButton(
                onPressed: () => context.pop(),
                style: TextButton.styleFrom(
                  foregroundColor: CouleursMarque.ardoise,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                child: Text('Retour', style: styleOutfit(taille: 14, graisse: 600)),
              ),
            ],
          ),
        ],
      ),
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
    return ChampAvecLibelle(
      libelle: 'Code de vérification',
      enfant: TextFormField(
        key: const ValueKey('code'),
        controller: controleur,
        autofocus: true,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 6,
        autofillHints: const [AutofillHints.oneTimeCode],
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        cursorColor: CouleursMarque.vertCnx,
        style: styleOutfit(taille: 20, graisse: 700, couleur: CouleursMarque.encre, espacement: 10),
        decoration: decorationAcces(indication: '123456').copyWith(counterText: ''),
        validator: (valeur) =>
            valeur == null || valeur.length != 6 ? 'Le code contient 6 chiffres.' : null,
        onFieldSubmitted: (_) => surValidation(),
      ),
    );
  }
}
