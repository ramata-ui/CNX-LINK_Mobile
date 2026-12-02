import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/boutons.dart';
import '../../composants/champ_texte.dart';
import '../../composants/feuille_confirmation.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_profil.dart';
import 'modeles_profil.dart';

// Fenêtres du bas de l'écran pour la sécurité du compte, reprises des tiroirs du
// site web : mot de passe, adresse e-mail, double authentification.

Future<void> _ouvrir(BuildContext context, Widget contenu) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: CouleursCnx.surface,
  builder: (contexte) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(contexte).bottom),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: contenu,
      ),
    ),
  ),
);

Future<void> ouvrirChangementMotDePasse(BuildContext context) =>
    _ouvrir(context, const _ChangementMotDePasse());

Future<void> ouvrirChangementEmail(BuildContext context, String emailActuel) =>
    _ouvrir(context, _ChangementEmail(emailActuel: emailActuel));

Future<void> ouvrirActivationDoubleAuthentification(
  BuildContext context, {
  required bool reprise,
}) => _ouvrir(context, _ActivationDoubleAuthentification(reprise: reprise));

Future<void> ouvrirDesactivationDoubleAuthentification(BuildContext context) =>
    _ouvrir(context, const _DesactivationDoubleAuthentification());

Future<void> ouvrirCodesRecuperation(BuildContext context) =>
    _ouvrir(context, const _GestionCodesRecuperation());

class _Titre extends StatelessWidget {
  const _Titre(this.titre, this.texte);

  final String titre;
  final String texte;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(titre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(
        texte,
        style: const TextStyle(fontSize: 13.5, height: 1.45, color: CouleursCnx.texteSecondaire),
      ),
      const SizedBox(height: 18),
    ],
  );
}

String? _requis(String? valeur, String libelle) =>
    (valeur ?? '').trim().isEmpty ? '$libelle est obligatoire.' : null;

// ----- Mot de passe : PUT /change-password -----

class _ChangementMotDePasse extends ConsumerStatefulWidget {
  const _ChangementMotDePasse();

  @override
  ConsumerState<_ChangementMotDePasse> createState() => _ChangementMotDePasseState();
}

class _ChangementMotDePasseState extends ConsumerState<_ChangementMotDePasse> {
  final _formulaire = GlobalKey<FormState>();
  final _actuel = TextEditingController();
  final _nouveau = TextEditingController();
  final _confirmation = TextEditingController();
  bool _enCours = false;
  Map<String, String> _erreurs = const {};

  @override
  void dispose() {
    _actuel.dispose();
    _nouveau.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreurs = const {};
    });
    final resultat = await ref
        .read(depotProfilProvider)
        .changerMotDePasse(
          actuel: _actuel.text,
          nouveau: _nouveau.text,
          confirmation: _confirmation.text,
        );
    if (!mounted) return;
    setState(() => _enCours = false);
    switch (resultat) {
      case Succes():
        await ref.read(utilisateurConnecteProvider.notifier).recharger();
        if (!mounted) return;
        // La feuille se ferme : la confirmation s'ouvre depuis l'écran du dessous.
        final navigateur = Navigator.of(context)..pop();
        await afficherConfirmation(
          navigateur.context,
          titre: 'Mot de passe modifié !',
          texte:
              'Utilisez-le dès votre prochaine connexion. '
              'Vous pouvez le changer à nouveau quand vous voulez.',
        );
      case Echec(erreur: ValidationException(:final erreursChamps, :final message)):
        if (erreursChamps.isEmpty) afficherMessage(context, message, erreur: true);
        setState(() => _erreurs = erreursChamps);
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formulaire,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Titre(
            'Changer le mot de passe',
            'Saisissez votre mot de passe actuel, puis le nouveau deux fois.',
          ),
          ChampTexte(
            libelle: 'Mot de passe actuel',
            controleur: _actuel,
            motDePasse: true,
            erreur: _erreurs['current_password'],
            validation: (v) => _requis(v, 'Le mot de passe actuel'),
          ),
          const SizedBox(height: 14),
          ChampTexte(
            libelle: 'Nouveau mot de passe',
            controleur: _nouveau,
            motDePasse: true,
            erreur: _erreurs['password'],
            validation: (v) => (v ?? '').length < 8 ? 'Au moins 8 caractères.' : null,
          ),
          const SizedBox(height: 14),
          ChampTexte(
            libelle: 'Confirmer le nouveau mot de passe',
            controleur: _confirmation,
            motDePasse: true,
            validation: (v) =>
                v != _nouveau.text ? 'Les deux mots de passe ne correspondent pas.' : null,
          ),
          const SizedBox(height: 20),
          BoutonPrincipal(
            libelle: 'Enregistrer',
            enChargement: _enCours,
            surAppui: _enCours ? null : _valider,
          ),
        ],
      ),
    );
  }
}

// ----- Adresse e-mail : demande validée par l'équipe CNX -----

class _ChangementEmail extends ConsumerStatefulWidget {
  const _ChangementEmail({required this.emailActuel});

  final String emailActuel;

  @override
  ConsumerState<_ChangementEmail> createState() => _ChangementEmailState();
}

class _ChangementEmailState extends ConsumerState<_ChangementEmail> {
  final _formulaire = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _enCours = false;
  bool _verification = true;
  DemandeChangementEmail? _demande;

  @override
  void initState() {
    super.initState();
    // Une seconde demande serait refusée : on vérifie d'abord s'il y en a une en attente.
    ref.read(depotProfilProvider).maDemandeEmail().then((resultat) {
      if (!mounted) return;
      setState(() {
        _verification = false;
        if (resultat case Succes(:final donnee)) _demande = donnee;
      });
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() => _enCours = true);
    final resultat = await ref
        .read(depotProfilProvider)
        .demanderChangementEmail(nouvelEmail: _email.text.trim(), motDePasse: _motDePasse.text);
    if (!mounted) return;
    setState(() => _enCours = false);
    switch (resultat) {
      case Succes():
        final navigateur = Navigator.of(context)..pop();
        await afficherConfirmation(
          navigateur.context,
          titre: 'Demande envoyée !',
          texte:
              "L'équipe CNX la validera avant le changement. "
              "Votre adresse actuelle reste valable d'ici là.",
        );
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final demande = _demande;
    return Form(
      key: _formulaire,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Titre(
            "Changer l'adresse e-mail",
            "Votre demande est validée par l'équipe CNX avant le changement.",
          ),
          Text(
            'Adresse actuelle : ${widget.emailActuel}',
            style: const TextStyle(fontSize: 13.5, color: CouleursCnx.texteCorps),
          ),
          const SizedBox(height: 14),
          if (_verification)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (demande != null && demande.enAttente)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFDF3EA),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Une demande vers ${demande.nouvelEmail} est déjà en attente de traitement.',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFFB4531F),
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else ...[
            ChampTexte(
              libelle: 'Nouvelle adresse e-mail',
              controleur: _email,
              typeClavier: TextInputType.emailAddress,
              validation: (v) {
                final valeur = (v ?? '').trim();
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(valeur)) {
                  return 'Adresse e-mail invalide.';
                }
                if (valeur.toLowerCase() == widget.emailActuel.toLowerCase()) {
                  return "C'est déjà votre adresse.";
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            ChampTexte(
              libelle: 'Mot de passe actuel',
              controleur: _motDePasse,
              motDePasse: true,
              validation: (v) => _requis(v, 'Le mot de passe actuel'),
            ),
            const SizedBox(height: 20),
            BoutonPrincipal(
              libelle: 'Envoyer la demande',
              enChargement: _enCours,
              surAppui: _enCours ? null : _envoyer,
            ),
          ],
        ],
      ),
    );
  }
}

// ----- Double authentification -----

class _ActivationDoubleAuthentification extends ConsumerStatefulWidget {
  const _ActivationDoubleAuthentification({required this.reprise});

  // Activation déjà commencée : on reprend la même clé au lieu d'en créer une nouvelle.
  final bool reprise;

  @override
  ConsumerState<_ActivationDoubleAuthentification> createState() =>
      _ActivationDoubleAuthentificationState();
}

class _ActivationDoubleAuthentificationState
    extends ConsumerState<_ActivationDoubleAuthentification> {
  final _code = TextEditingController();
  String? _cle;
  String? _erreurCle;
  bool _enCours = false;
  List<String>? _codesRecuperation;

  @override
  void initState() {
    super.initState();
    final depot = ref.read(depotProfilProvider);
    (widget.reprise ? depot.configurationEnCours() : depot.demarrerDoubleAuthentification()).then((
      resultat,
    ) {
      if (!mounted) return;
      setState(() {
        switch (resultat) {
          case Succes(:final donnee):
            _cle = donnee.cleSecrete;
          case Echec(:final erreur):
            _erreurCle = erreur.message;
        }
      });
    });
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _confirmer() async {
    final code = _code.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      afficherMessage(
        context,
        'Saisissez les 6 chiffres affichés par votre application.',
        erreur: true,
      );
      return;
    }
    setState(() => _enCours = true);
    final resultat = await ref.read(depotProfilProvider).confirmerDoubleAuthentification(code);
    if (!mounted) return;
    setState(() => _enCours = false);
    switch (resultat) {
      case Succes(:final donnee):
        ref.invalidate(doubleAuthentificationProvider);
        setState(() => _codesRecuperation = donnee);
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final codes = _codesRecuperation;
    if (codes != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Titre(
            'Double authentification activée',
            'Gardez ces codes de récupération en lieu sûr : chacun permet une connexion si vous perdez votre téléphone.',
          ),
          _ListeCodes(codes: codes),
          const SizedBox(height: 20),
          BoutonPrincipal(libelle: 'Terminé', surAppui: () => Navigator.pop(context)),
        ],
      );
    }
    final cle = _cle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Titre(
          'Activer la double authentification',
          "1. Dans votre application d'authentification (Google Authenticator, Microsoft Authenticator…), ajoutez un compte avec la clé ci-dessous.\n2. Saisissez le code à 6 chiffres qu'elle affiche.",
        ),
        if (_erreurCle != null)
          Text(_erreurCle!, style: const TextStyle(color: CouleursCnx.erreur, fontSize: 13.5))
        else if (cle == null)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else ...[
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F6F5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SelectableText(
                    cle,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Copier la clé',
                  icon: const Icon(Icons.copy_rounded, size: 20),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: cle));
                    afficherMessage(context, 'Clé copiée.');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ChampTexte(
            libelle: 'Code à 6 chiffres',
            controleur: _code,
            typeClavier: TextInputType.number,
            indication: '123456',
          ),
          const SizedBox(height: 20),
          BoutonPrincipal(
            libelle: 'Confirmer',
            enChargement: _enCours,
            surAppui: _enCours ? null : _confirmer,
          ),
        ],
      ],
    );
  }
}

class _DesactivationDoubleAuthentification extends ConsumerStatefulWidget {
  const _DesactivationDoubleAuthentification();

  @override
  ConsumerState<_DesactivationDoubleAuthentification> createState() =>
      _DesactivationDoubleAuthentificationState();
}

class _DesactivationDoubleAuthentificationState
    extends ConsumerState<_DesactivationDoubleAuthentification> {
  final _motDePasse = TextEditingController();
  bool _enCours = false;

  @override
  void dispose() {
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _desactiver() async {
    if (_motDePasse.text.isEmpty) return;
    setState(() => _enCours = true);
    final resultat = await ref
        .read(depotProfilProvider)
        .desactiverDoubleAuthentification(_motDePasse.text);
    if (!mounted) return;
    setState(() => _enCours = false);
    switch (resultat) {
      case Succes():
        ref.invalidate(doubleAuthentificationProvider);
        Navigator.pop(context);
        afficherMessage(context, 'Double authentification désactivée.');
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Titre(
          'Désactiver la double authentification',
          'Confirmez avec votre mot de passe actuel.',
        ),
        ChampTexte(libelle: 'Mot de passe actuel', controleur: _motDePasse, motDePasse: true),
        const SizedBox(height: 20),
        SizedBox(
          height: 48,
          child: FilledButton(
            onPressed: _enCours ? null : _desactiver,
            style: FilledButton.styleFrom(
              backgroundColor: CouleursCnx.erreur,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _enCours
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Désactiver', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

class _GestionCodesRecuperation extends ConsumerStatefulWidget {
  const _GestionCodesRecuperation();

  @override
  ConsumerState<_GestionCodesRecuperation> createState() => _GestionCodesRecuperationState();
}

class _GestionCodesRecuperationState extends ConsumerState<_GestionCodesRecuperation> {
  List<String>? _codes;
  String? _erreur;
  bool _enCours = false;

  @override
  void initState() {
    super.initState();
    _charger(ref.read(depotProfilProvider).codesRecuperation());
  }

  Future<void> _charger(Future<Resultat<List<String>>> appel) async {
    setState(() => _enCours = true);
    final resultat = await appel;
    if (!mounted) return;
    setState(() {
      _enCours = false;
      switch (resultat) {
        case Succes(:final donnee):
          _codes = donnee;
          _erreur = null;
        case Echec(:final erreur):
          _erreur = erreur.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final codes = _codes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Titre(
          'Codes de récupération',
          'Chaque code permet une connexion sans votre application. Régénérer les codes rend les anciens inutilisables.',
        ),
        if (_erreur != null)
          Text(_erreur!, style: const TextStyle(color: CouleursCnx.erreur, fontSize: 13.5)),
        if (codes == null && _enCours)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else if (codes != null)
          _ListeCodes(codes: codes),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: _enCours
              ? null
              : () => _charger(ref.read(depotProfilProvider).regenererCodesRecuperation()),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Régénérer les codes'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(46),
            foregroundColor: CouleursCnx.primaire,
          ),
        ),
      ],
    );
  }
}

class _ListeCodes extends StatelessWidget {
  const _ListeCodes({required this.codes});

  final List<String> codes;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6F5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              for (final code in codes)
                Text(
                  code,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: codes.join('\n')));
                afficherMessage(context, 'Codes copiés.');
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copier'),
            ),
          ),
        ],
      ),
    );
  }
}
