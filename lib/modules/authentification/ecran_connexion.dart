import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/session.dart';
import 'depot_authentification.dart';
import 'modeles_authentification.dart';
import 'style_acces.dart';
import 'validations.dart';

// Écran de connexion, comme la page de connexion du site web : carte blanche sur
// le fond nuit, logo, champs à libellé flottant, « Rester connecté », « Mot de
// passe oublié ? », bouton vert, « Demande d'accès », textes et mention légale.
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
    return EcranAcces(
      carte: CarteAcces(
        enfants: [
          const EnteteCarteAcces(titre: 'Bienvenue !', texte: 'Accès réservé aux membres du réseau CNX 4.0.'),
          const SizedBox(height: 24),
          Form(
            key: _formulaire,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChampAcces(
                    libelle: 'Adresse e-mail professionnelle',
                    indication: 'prenom.nom@entreprise.com',
                    icone: Icons.mail_outline_rounded,
                    controleur: _email,
                    typeClavier: TextInputType.emailAddress,
                    actionClavier: TextInputAction.next,
                    autofill: const [AutofillHints.email],
                    validation: validerEmail,
                  ),
                  const SizedBox(height: 16),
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
          const SizedBox(height: 6),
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
                          activeColor: CouleursAcces.vert,
                        ),
                      ),
                      const Text('Rester connecté', style: TextStyle(fontSize: 14, color: CouleursAcces.libelle)),
                    ],
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.push(Routes.motDePasseOublie),
                style: TextButton.styleFrom(foregroundColor: CouleursAcces.vert, padding: const EdgeInsets.symmetric(horizontal: 4)),
                child: const Text('Mot de passe oublié ?', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_erreur != null) ...[BandeauErreur(_erreur!), const SizedBox(height: 12)],
          BoutonDegrade(libelle: 'Se connecter', enChargement: _enCours, surAppui: _seConnecter),
          const SizedBox(height: 20),
          const SeparateurOu(),
          const SizedBox(height: 20),
          BoutonContour(libelle: "Demande d'accès", surAppui: () => context.push(Routes.demandeAcces)),
          const SizedBox(height: 20),
          const TexteDiscretAcces(
            'CNX LINK est le One Stop Link intelligent de CNX 4.0 : clients, fournisseurs et partenaires réunis '
            'dans un environnement unifié, sécurisé et personnalisé.',
          ),
          const Divider(height: 28, color: CouleursAcces.trait),
          const TexteDiscretAcces("Chaque demande d'accès est validée par CNX 4.0 avant l'ouverture de votre compte CNX LINK."),
          const SizedBox(height: 18),
          const MentionLegale(),
        ],
      ),
    );
  }
}
