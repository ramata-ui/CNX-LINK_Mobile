import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/boutons.dart';
import '../../composants/champ_texte.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/session.dart';
import '../../noyau/theme/couleurs.dart';
import 'cadre_authentification.dart';
import 'depot_authentification.dart';
import 'modeles_authentification.dart';
import 'validations.dart';

// Écran de connexion (maquette « Connexion »).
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
    return CadreAuthentification(
      entete: const _Accroche(),
      enfants: [
        const LogoCarte(),
        const SizedBox(height: 6),
        const Text(
          'Accès réservé aux membres du réseau CNX 4.0.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
        ),
        const SizedBox(height: 16),
        Form(
          key: _formulaire,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ChampTexte(
                  libelle: 'Adresse e-mail professionnelle',
                  indication: 'prenom.nom@entreprise.com',
                  controleur: _email,
                  typeClavier: TextInputType.emailAddress,
                  actionClavier: TextInputAction.next,
                  autofill: const [AutofillHints.email],
                  validation: validerEmail,
                ),
                const SizedBox(height: 14),
                ChampTexte(
                  libelle: 'Mot de passe',
                  indication: 'Votre mot de passe',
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
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            InkWell(
              onTap: () => setState(() => _resterConnecte = !_resterConnecte),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: _resterConnecte,
                    onChanged: (valeur) => setState(() => _resterConnecte = valeur ?? true),
                  ),
                  const Text('Rester connecté', style: TextStyle(fontSize: 14, color: CouleursCnx.texteCorps)),
                ],
              ),
            ),
            TextButton(
              onPressed: () => context.push(Routes.motDePasseOublie),
              style: TextButton.styleFrom(foregroundColor: CouleursCnx.primaire),
              child: const Text('Mot de passe oublié ?', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        if (_erreur != null) ...[BandeauErreur(_erreur!), const SizedBox(height: 12)],
        BoutonPrincipal(libelle: 'Se connecter', enChargement: _enCours, surAppui: _seConnecter),
        const SizedBox(height: 8),
        BoutonSecondaire(libelle: 'Demander un accès', surAppui: () => context.push(Routes.demandeAcces)),
      ],
    );
  }
}

// Texte d'accroche au-dessus de la carte, comme sur la page de connexion du site web.
class _Accroche extends StatelessWidget {
  const _Accroche();

  @override
  Widget build(BuildContext context) {
    const pastilles = ['CNX LINK', 'CNX ONE', 'CNX INFRA'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PLATEFORMES DIGITALES',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1, color: Color(0xFF34C982)),
        ),
        const SizedBox(height: 10),
        const Text(
          'Les 3 plateformes digitales qui industrialisent les capacités',
          style: TextStyle(fontSize: 23, height: 1.26, fontWeight: FontWeight.w700, color: Colors.white),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final pastille in pastilles)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF475569)),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  pastille,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: CouleursCnx.texteMenu),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
