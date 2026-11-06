import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/boutons.dart';
import '../../composants/champ_texte.dart';
import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_profil.dart';
import 'ecran_profil.dart';
import 'feuilles_securite.dart';
import 'modeles_profil.dart';

// Paramètres, comme la maquette et les paramètres du site web : onglet
// « Notifications & sécurité » et, avec son droit, onglet « Mon équipe ».
class EcranParametres extends ConsumerStatefulWidget {
  const EcranParametres({super.key, this.surEquipe = false});

  final bool surEquipe;

  @override
  ConsumerState<EcranParametres> createState() => _EcranParametresState();
}

class _EcranParametresState extends ConsumerState<EcranParametres> {
  late bool _surEquipe = widget.surEquipe;

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final avecEquipe = utilisateur != null && EcranProfil.peutGererEquipe(utilisateur);
    final surEquipe = _surEquipe && avecEquipe;

    return Scaffold(
      backgroundColor: CouleursCnx.fondEcran,
      body: Column(
        children: [
          const Entete(titre: 'Paramètres', avecRetour: true),
          if (avecEquipe)
            Material(
              color: CouleursCnx.surface,
              child: Row(
                children: [
                  _Onglet(libelle: 'Notifications & Sécurité', choisi: !surEquipe, surAppui: () => setState(() => _surEquipe = false)),
                  _Onglet(libelle: 'Mon équipe', choisi: surEquipe, surAppui: () => setState(() => _surEquipe = true)),
                ],
              ),
            ),
          Expanded(
            child: utilisateur == null
                ? const AffichageChargement()
                : surEquipe
                    ? const _MonEquipe()
                    : _Securite(utilisateur: utilisateur),
          ),
        ],
      ),
    );
  }
}

class _Onglet extends StatelessWidget {
  const _Onglet({required this.libelle, required this.choisi, required this.surAppui});

  final String libelle;
  final bool choisi;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          onTap: choisi ? null : surAppui,
          child: Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: choisi ? CouleursCnx.primaireVif : const Color(0xFFEEF0F2), width: choisi ? 2 : 1),
              ),
            ),
            child: Text(
              libelle,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: choisi ? CouleursCnx.texte : CouleursCnx.texteSecondaire),
            ),
          ),
        ),
      );
}

class _Carte extends StatelessWidget {
  const _Carte({required this.enfants, this.padding = const EdgeInsets.all(16)});

  final List<Widget> enfants;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: CouleursCnx.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFEDEFF2)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: enfants),
      );
}

const _styleTitre = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);
const _styleTexte = TextStyle(fontSize: 13, height: 1.4, color: CouleursCnx.texteSecondaire);

class _BoutonChanger extends StatelessWidget {
  const _BoutonChanger({required this.surAppui, this.libelle = 'Changer'});

  final VoidCallback surAppui;
  final String libelle;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: surAppui,
        style: OutlinedButton.styleFrom(
          foregroundColor: CouleursCnx.texte,
          minimumSize: const Size(0, 44),
          side: const BorderSide(color: Color(0xFFE5E7EB)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        child: Text(libelle),
      );
}

// ----- Notifications & sécurité -----

class _Securite extends ConsumerWidget {
  const _Securite({required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = utilisateur;
    return RefreshIndicator(
      color: CouleursCnx.primaire,
      onRefresh: () async {
        ref.invalidate(preferenceEmailProvider);
        ref.invalidate(doubleAuthentificationProvider);
        await ref.read(utilisateurConnecteProvider.notifier).recharger();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          const _Notifications(),
          const SizedBox(height: 12),
          _Carte(
            enfants: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Mot de passe', style: _styleTitre),
                        Text(
                          u.motDePasseModifieLe == null ? 'Jamais modifié' : 'Modifié le ${FormatCnx.dateLongue(u.motDePasseModifieLe!)}',
                          style: _styleTexte,
                        ),
                      ],
                    ),
                  ),
                  _BoutonChanger(surAppui: () => ouvrirChangementMotDePasse(context)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Adresse email', style: _styleTitre),
                        Text(u.email, maxLines: 1, overflow: TextOverflow.ellipsis, style: _styleTexte),
                      ],
                    ),
                  ),
                  _BoutonChanger(surAppui: () => ouvrirChangementEmail(context, u.email)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const _DoubleAuthentification(),
          const SizedBox(height: 12),
          _Carte(
            enfants: [
              const Text('Informations de sécurité', style: _styleTitre),
              const SizedBox(height: 12),
              _Information(libelle: 'Statut du compte', valeur: u.estActif ? 'Actif' : 'Inactif'),
              if (u.derniereConnexion != null)
                _Information(
                  libelle: 'Dernière connexion',
                  valeur: '${FormatCnx.dateLongue(u.derniereConnexion!)} à ${FormatCnx.heure(u.derniereConnexion!)}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Information extends StatelessWidget {
  const _Information({required this.libelle, required this.valeur});

  final String libelle;
  final String valeur;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(child: Text(libelle, style: _styleTexte)),
            Text(valeur, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: CouleursCnx.texteCorps)),
          ],
        ),
      );
}

class _Notifications extends ConsumerStatefulWidget {
  const _Notifications();

  @override
  ConsumerState<_Notifications> createState() => _NotificationsState();
}

class _NotificationsState extends ConsumerState<_Notifications> {
  bool? _emailEnCours;

  Future<void> _basculerEmail(bool activer) async {
    setState(() => _emailEnCours = activer);
    final resultat = await ref.read(depotProfilProvider).modifierPreferenceEmail(activer);
    if (!mounted) return;
    setState(() => _emailEnCours = null);
    switch (resultat) {
      case Succes():
        ref.invalidate(preferenceEmailProvider);
        afficherMessage(context, activer ? 'Notifications par e-mail activées.' : 'Notifications par e-mail désactivées.');
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.watch(preferenceEmailProvider);
    final valeurEmail = _emailEnCours ?? email.value ?? true;
    return _Carte(
      enfants: [
        // Les notifications push du téléphone arrivent avec la tâche 15 (changement côté serveur).
        Row(
          children: [
            const Expanded(child: Text('Notifications Push', style: _styleTitre)),
            Switch(value: false, onChanged: null, activeTrackColor: CouleursCnx.primaire),
          ],
        ),
        const Text('Bientôt disponibles sur le téléphone.', style: _styleTexte),
        const SizedBox(height: 14),
        Row(
          children: [
            const Expanded(child: Text('Notifications Email', style: _styleTitre)),
            Switch(
              value: valeurEmail,
              activeTrackColor: CouleursCnx.primaire,
              onChanged: email.hasValue && _emailEnCours == null ? _basculerEmail : null,
            ),
          ],
        ),
        const Text('Messages de projet, requêtes, rendez-vous et mises à jour importantes.', style: _styleTexte),
      ],
    );
  }
}

class _DoubleAuthentification extends ConsumerWidget {
  const _DoubleAuthentification();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statut = ref.watch(doubleAuthentificationProvider);
    final activee = statut.value?.activee ?? false;
    final enAttente = statut.value?.enAttenteConfirmation ?? false;
    final (fond, texte, libelle) = activee
        ? (const Color(0xFFF2F8F5), CouleursCnx.primaire, 'Activée')
        : (const Color(0xFFFDECEA), CouleursCnx.erreur, 'Désactivée');

    return _Carte(
      enfants: [
        Row(
          children: [
            const Expanded(child: Text('Double authentification', style: _styleTitre)),
            if (statut.hasValue)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(12)),
                child: Text(libelle, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: texte)),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          activee
              ? 'Un code de votre application vous est demandé à chaque connexion.'
              : 'Ajoutez une couche de sécurité avec un code à usage unique.',
          style: _styleTexte,
        ),
        const SizedBox(height: 12),
        if (statut.isLoading && !statut.hasValue)
          const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)))
        else if (statut.hasError)
          TextButton(onPressed: () => ref.invalidate(doubleAuthentificationProvider), child: const Text('Réessayer'))
        else if (activee)
          Row(
            children: [
              Expanded(child: _BoutonChanger(libelle: 'Codes de récupération', surAppui: () => ouvrirCodesRecuperation(context))),
              const SizedBox(width: 10),
              TextButton(
                onPressed: () => ouvrirDesactivationDoubleAuthentification(context),
                style: TextButton.styleFrom(foregroundColor: CouleursCnx.erreur, minimumSize: const Size(0, 44)),
                child: const Text('Désactiver', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          )
        else
          BoutonPrincipal(
            libelle: enAttente ? "Reprendre l'activation" : 'Activer',
            surAppui: () => ouvrirActivationDoubleAuthentification(context, reprise: enAttente),
          ),
      ],
    );
  }
}

// ----- Mon équipe (client.members.manage) -----

class _MonEquipe extends ConsumerStatefulWidget {
  const _MonEquipe();

  @override
  ConsumerState<_MonEquipe> createState() => _MonEquipeState();
}

class _MonEquipeState extends ConsumerState<_MonEquipe> {
  int? _idEnCours;

  Future<void> _changerRole(MembreEquipe membre, List<RoleEquipe> roles) async {
    final choix = await showModalBottomSheet<RoleEquipe>(
      context: context,
      showDragHandle: true,
      backgroundColor: CouleursCnx.surface,
      builder: (contexte) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Rôle de ${membre.nom}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            ),
            for (final role in roles)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                title: Text(role.nom, style: TextStyle(fontWeight: role.id == membre.idRole ? FontWeight.w700 : FontWeight.w500)),
                trailing: role.id == membre.idRole ? const Icon(Icons.check_rounded, color: CouleursCnx.primaire) : null,
                onTap: () => Navigator.pop(contexte, role),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choix == null || choix.id == membre.idRole || !mounted) return;
    setState(() => _idEnCours = membre.id);
    final resultat = await ref.read(depotProfilProvider).changerRoleMembre(membre.id, choix.id);
    if (!mounted) return;
    setState(() => _idEnCours = null);
    switch (resultat) {
      case Succes():
        ref.invalidate(membresEquipeProvider);
        afficherMessage(context, 'Rôle de ${membre.nom} mis à jour.');
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final membres = ref.watch(membresEquipeProvider);
    final roles = ref.watch(rolesEquipeProvider).value ?? const <RoleEquipe>[];

    return AffichageAsynchrone(
      valeur: membres,
      surReessai: () => ref.invalidate(membresEquipeProvider),
      contenu: (liste) => RefreshIndicator(
        color: CouleursCnx.primaire,
        onRefresh: () async {
          ref.invalidate(rolesEquipeProvider);
          final _ = await ref.refresh(membresEquipeProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            _Carte(
              padding: EdgeInsets.zero,
              enfants: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Membres (${liste.length})', style: _styleTitre),
                      const Text('Les rôles disponibles sont gérés par votre cabinet.', style: _styleTexte),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => _ouvrirInvitation(context, roles),
                        icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                        label: const Text('Inviter un membre'),
                        style: FilledButton.styleFrom(
                          backgroundColor: CouleursCnx.primaire,
                          minimumSize: const Size.fromHeight(44),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                ),
                if (liste.isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 20),
                    child: Text("Aucun membre pour l'instant.", textAlign: TextAlign.center, style: _styleTexte),
                  )
                else
                  for (final membre in liste) ...[
                    const Divider(height: 1, thickness: 1, color: Color(0xFFF1F2F4)),
                    _LigneMembre(
                      membre: membre,
                      enCours: _idEnCours == membre.id,
                      surRole: roles.isEmpty ? null : () => _changerRole(membre, roles),
                    ),
                  ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LigneMembre extends StatelessWidget {
  const _LigneMembre({required this.membre, required this.enCours, required this.surRole});

  final MembreEquipe membre;
  final bool enCours;
  final VoidCallback? surRole;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: CouleursCnx.fondAvatar,
            child: Text(
              FormatCnx.initiales(membre.nom),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: CouleursCnx.texteAvatar),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(membre.nom, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                Text(membre.email, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (enCours)
            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          else
            ActionChip(
              onPressed: surRole,
              backgroundColor: CouleursCnx.fondEcran,
              side: const BorderSide(color: Color(0xFFE2E5E9)),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: Text(
                      membre.role ?? 'Aucun rôle reconnu',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (surRole != null) const Icon(Icons.expand_more_rounded, size: 16),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> _ouvrirInvitation(BuildContext context, List<RoleEquipe> roles) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: CouleursCnx.surface,
      builder: (contexte) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(contexte).bottom),
        child: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: _Invitation(roles: roles))),
      ),
    );

class _Invitation extends ConsumerStatefulWidget {
  const _Invitation({required this.roles});

  final List<RoleEquipe> roles;

  @override
  ConsumerState<_Invitation> createState() => _InvitationState();
}

class _InvitationState extends ConsumerState<_Invitation> {
  final _formulaire = GlobalKey<FormState>();
  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  final _email = TextEditingController();
  RoleEquipe? _role;
  bool _enCours = false;
  Map<String, String> _erreurs = const {};

  @override
  void dispose() {
    _prenom.dispose();
    _nom.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _inviter() async {
    if (!_formulaire.currentState!.validate()) return;
    setState(() {
      _enCours = true;
      _erreurs = const {};
    });
    final resultat = await ref.read(depotProfilProvider).inviterMembre(
          email: _email.text.trim(),
          prenom: _prenom.text.trim(),
          nom: _nom.text.trim(),
          idRole: _role?.id,
        );
    if (!mounted) return;
    setState(() => _enCours = false);
    switch (resultat) {
      case Succes():
        ref.invalidate(membresEquipeProvider);
        Navigator.pop(context);
        afficherMessage(context, 'Invitation envoyée : ses identifiants partent par e-mail.');
      case Echec(erreur: ValidationException(:final erreursChamps, :final message)):
        setState(() => _erreurs = erreursChamps);
        if (erreursChamps.isEmpty) afficherMessage(context, message, erreur: true);
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  String? _requis(String? v) => (v ?? '').trim().isEmpty ? 'Champ requis' : null;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formulaire,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Inviter un membre', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Son compte est créé dans votre entreprise ; ses identifiants lui sont envoyés par e-mail.', style: _styleTexte),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: ChampTexte(libelle: 'Prénom *', controleur: _prenom, erreur: _erreurs['first_name'], validation: _requis)),
              const SizedBox(width: 12),
              Expanded(child: ChampTexte(libelle: 'Nom *', controleur: _nom, erreur: _erreurs['last_name'], validation: _requis)),
            ],
          ),
          const SizedBox(height: 14),
          ChampTexte(
            libelle: 'E-mail *',
            controleur: _email,
            typeClavier: TextInputType.emailAddress,
            erreur: _erreurs['email'],
            validation: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Adresse e-mail invalide.',
          ),
          if (widget.roles.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text('Rôle', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CouleursCnx.texteCorps)),
            const SizedBox(height: 6),
            DropdownButtonFormField<RoleEquipe>(
              initialValue: _role,
              isExpanded: true,
              hint: const Text('Rôle par défaut'),
              items: [for (final role in widget.roles) DropdownMenuItem(value: role, child: Text(role.nom))],
              onChanged: (role) => setState(() => _role = role),
            ),
          ],
          const SizedBox(height: 20),
          BoutonPrincipal(libelle: "Envoyer l'invitation", enChargement: _enCours, surAppui: _enCours ? null : _inviter),
        ],
      ),
    );
  }
}
