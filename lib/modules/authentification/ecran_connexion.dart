import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/marque_landing.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/session.dart';
import 'depot_authentification.dart';
import 'modeles_authentification.dart';
import 'style_acces.dart';
import 'validations.dart';

// Écran de connexion : logo CNX Link et Linky qui fait coucou en haut, titre
// « Bon retour, connectez-vous. », champs e-mail et mot de passe avec icône,
// « Rester connecté », « Mot de passe oublié ? », bouton vert et mention légale.
// Après POST /login : session ouverte (le routeur part vers le tableau de bord),
// ou passage à l'écran de double authentification.
class EcranConnexion extends ConsumerStatefulWidget {
  const EcranConnexion({super.key});

  @override
  ConsumerState<EcranConnexion> createState() => _EcranConnexionState();
}

class _EcranConnexionState extends ConsumerState<EcranConnexion> {
  final _formulaire = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _resterConnecte = true;
  bool _enCours = false;

  @override
  void dispose() {
    _email.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _seConnecter() async {
    if (!_formulaire.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _enCours = true);

    final resultat = await ref
        .read(depotAuthentificationProvider)
        .connecter(email: _email.text.trim(), motDePasse: _motDePasse.text);
    if (!mounted) return;

    switch (resultat) {
      case Succes(donnee: ConnexionReussie(:final jeton, :final jetonRenouvellement)):
        afficherMessage(context, 'Connexion réussie');
        await ref
            .read(sessionProvider.notifier)
            .ouvrir(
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
      // Comme le site web : l'échec s'affiche en toast, avec Linky « oups ».
      case Echec(:final erreur):
        setState(() => _enCours = false);
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return EcranAcces(
      avecNom: true,
      // Même Linky qui salue que sur la première page de la présentation.
      animation: 'assets/images/linky/presentation/salue.webp',
      carte: CarteAcces(
        enfants: [
          const EnteteCarteAcces(titre: 'Bon retour,\nconnectez-vous.', centre: true),
          const SizedBox(height: 22),
          Form(
            key: _formulaire,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChampAcces(
                    libelle: 'Adresse e-mail',
                    icone: Icons.mail_outline_rounded,
                    controleur: _email,
                    typeClavier: TextInputType.emailAddress,
                    actionClavier: TextInputAction.next,
                    autofill: const [AutofillHints.email],
                    validation: validerEmail,
                  ),
                  const SizedBox(height: 14),
                  ChampAcces(
                    libelle: 'Mot de passe',
                    icone: Icons.lock_outline_rounded,
                    controleur: _motDePasse,
                    motDePasse: true,
                    actionClavier: TextInputAction.done,
                    autofill: const [AutofillHints.password],
                    validation: (valeur) => exigerTexte(valeur, 'Le mot de passe'),
                    surValidation: (_) => _seConnecter(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Wrap : sur un écran étroit ou avec une grande police, le lien passe à la ligne au lieu de déborder.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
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
                          activeColor: CouleursMarque.vertCnx,
                        ),
                      ),
                      Text('Rester connecté', style: styleOutfit(couleur: CouleursMarque.ardoise)),
                    ],
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.push(Routes.motDePasseOublie),
                style: TextButton.styleFrom(
                  foregroundColor: CouleursMarque.vertCnx,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                child: Text('Mot de passe oublié ?', style: styleOutfit(graisse: 600)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          BoutonAcces(libelle: 'Se connecter', enChargement: _enCours, surAppui: _seConnecter),
          const SizedBox(height: 28),
          const MentionLegale(),
        ],
      ),
    );
  }
}
