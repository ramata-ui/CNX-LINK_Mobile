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

// Écran de connexion, comme la page de connexion de la nouvelle landing sur
// téléphone : bandeau gris clair avec « CNX 4.0 » et l'accroche, puis logo CNX
// Link, champs Email et Mot de passe, « Rester connecté », « Mot de passe
// oublié ? », bouton vert, « Demande d'accès » et mention légale.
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
      bandeau: const TexteBandeau(
        titre: 'Réservé aux membres du réseau CNX 4.0',
        texte:
            'Clients, fournisseurs et partenaires réunis avec nos équipes dans un environnement unifié, sécurisé et personnalisé.',
      ),
      carte: CarteAcces(
        enfants: [
          const EnteteCarteAcces(),
          const SizedBox(height: 26),
          Form(
            key: _formulaire,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChampAcces(
                    libelle: 'Email',
                    indication: 'prenom.nom@entreprise.com',
                    controleur: _email,
                    typeClavier: TextInputType.emailAddress,
                    actionClavier: TextInputAction.next,
                    autofill: const [AutofillHints.email],
                    validation: validerEmail,
                  ),
                  const SizedBox(height: 18),
                  ChampAcces(
                    libelle: 'Mot de passe',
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
          BoutonMarque(libelle: 'Se connecter', enChargement: _enCours, surAppui: _seConnecter),
          const SizedBox(height: 22),
          const SeparateurOu(),
          const SizedBox(height: 22),
          BoutonMarque(
            libelle: "Demande d'accès",
            genre: GenreBoutonMarque.contourGris,
            surAppui: () => context.push(Routes.demandeAcces),
          ),
          const SizedBox(height: 24),
          const MentionLegale(
            avant:
                "Chaque demande d'accès est validée par CNX 4.0 avant l'ouverture de votre compte CNX LINK.",
          ),
        ],
      ),
    );
  }
}
