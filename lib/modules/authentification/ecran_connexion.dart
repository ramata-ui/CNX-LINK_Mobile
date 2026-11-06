import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/session.dart';
import 'depot_authentification.dart';
import 'modeles_authentification.dart';
import 'style_sombre.dart';
import 'validations.dart';

// Écran de connexion, sur le fond nuit de la page d'accueil du site web : logo,
// accroche, champs sombres, « Rester connecté », « Mot de passe oublié ? »,
// bouton vert, « Demande d'accès » et mention légale, avec les textes de la carte
// de connexion du site web.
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

    final resultat = await ref.read(depotAuthentificationProvider).connecter(email: _email.text.trim(), motDePasse: _motDePasse.text);
    if (!mounted) return;

    switch (resultat) {
      case Succes(donnee: ConnexionReussie(:final jeton, :final jetonRenouvellement)):
        await ref
            .read(sessionProvider.notifier)
            .ouvrir(jeton: jeton, jetonRenouvellement: jetonRenouvellement, resterConnecte: _resterConnecte);
      case Succes(donnee: DoubleAuthentificationRequise(:final jetonTemporaire)):
        setState(() => _enCours = false);
        context.push(Routes.doubleAuthentification, extra: (jetonTemporaire: jetonTemporaire, resterConnecte: _resterConnecte));
      case Echec(:final erreur):
        setState(() {
          _enCours = false;
          _erreur = erreur.message;
        });
    }
  }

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
                  const SizedBox(height: 28),
                  const LogoSombre(),
                  const Spacer(),
                  const SizedBox(height: 32),
                  const TitreSombre(titre: 'Bienvenue !', texte: 'Accès réservé aux membres du réseau CNX 4.0.'),
                  const SizedBox(height: 28),
                  _formulaireConnexion(),
                  const SizedBox(height: 22),
                  const SeparateurOu(),
                  const SizedBox(height: 22),
                  BoutonContour(libelle: "Demande d'accès", surAppui: () => context.push(Routes.demandeAcces)),
                  const SizedBox(height: 18),
                  const Text(
                    "Chaque demande d'accès est validée par CNX 4.0 avant l'ouverture de votre compte CNX LINK.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: CouleursSombres.texteDiscret, fontSize: 12.5, height: 1.45),
                  ),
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

  Widget _formulaireConnexion() {
    return Form(
      key: _formulaire,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChampSombre(
              indication: 'Adresse e-mail professionnelle',
              icone: Icons.mail_outline_rounded,
              controleur: _email,
              typeClavier: TextInputType.emailAddress,
              actionClavier: TextInputAction.next,
              autofill: const [AutofillHints.email],
              validation: validerEmail,
            ),
            const SizedBox(height: 14),
            ChampSombre(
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
                            activeColor: CouleursSombres.vert,
                            side: const BorderSide(color: CouleursSombres.texteDiscret, width: 1.5),
                          ),
                        ),
                        const Text('Rester connecté', style: TextStyle(fontSize: 13.5, color: CouleursSombres.texteClair)),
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
            BoutonDegrade(libelle: 'Se connecter', enChargement: _enCours, surAppui: _seConnecter),
          ],
        ),
      ),
    );
  }
}
