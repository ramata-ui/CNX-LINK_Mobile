import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/boutons.dart';
import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/push/service_push.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../visite_guidee/cible_visite.dart';
import 'depot_profil.dart';
import 'feuilles_securite.dart';

// Paramètres, comme les paramètres du site web : notifications et sécurité.
class EcranParametres extends ConsumerWidget {
  const EcranParametres({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;

    return Scaffold(
      backgroundColor: CouleursCnx.fondEcran,
      body: Column(
        children: [
          const Entete(titre: 'Notifications & sécurité', avecRetour: true),
          Expanded(
            child: utilisateur == null
                ? const AffichageChargement(forme: FormeSquelette.fiche)
                : _Securite(utilisateur: utilisateur),
          ),
        ],
      ),
    );
  }
}

class _Carte extends StatelessWidget {
  const _Carte({required this.enfants});

  final List<Widget> enfants;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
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
      textStyle: Theme.of(
        context,
      ).textTheme.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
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
          const CibleVisite(nom: 'parametres-notifications', child: _Notifications()),
          const SizedBox(height: 12),
          CibleVisite(
            nom: 'parametres-securite',
            child: _Carte(
              enfants: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Mot de passe', style: _styleTitre),
                          Text(
                            u.motDePasseModifieLe == null
                                ? 'Jamais modifié'
                                : 'Modifié le ${FormatCnx.dateLongue(u.motDePasseModifieLe!)}',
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
                          Text(
                            u.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _styleTexte,
                          ),
                        ],
                      ),
                    ),
                    _BoutonChanger(surAppui: () => ouvrirChangementEmail(context, u.email)),
                  ],
                ),
              ],
            ),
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
                  valeur:
                      '${FormatCnx.dateLongue(u.derniereConnexion!)} à ${FormatCnx.heure(u.derniereConnexion!)}',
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
        Text(
          valeur,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: CouleursCnx.texteCorps,
          ),
        ),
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

  // Interrupteur push : valeur affichée pendant l'envoi, puis celle du compte.
  bool? _pushEnCours;
  bool? _pushActif;
  bool _testEnCours = false;

  Future<void> _basculerPush(int idUtilisateur, bool activer) async {
    setState(() => _pushEnCours = activer);
    final resultat = await ref.read(servicePushProvider).changerAccord(idUtilisateur, activer);
    if (!mounted) return;
    setState(() => _pushEnCours = null);
    switch (resultat) {
      case Succes(:final donnee):
        setState(() => _pushActif = donnee);
        ref.read(utilisateurConnecteProvider.notifier).recharger();
        afficherMessage(
          context,
          donnee
              ? 'Notifications push activées sur ce téléphone.'
              : activer
              ? 'Autorisez les notifications de CNX Link dans les réglages du téléphone.'
              : 'Notifications push désactivées.',
          erreur: activer && !donnee,
        );
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  Future<void> _envoyerTest() async {
    setState(() => _testEnCours = true);
    final resultat = await ref.read(servicePushProvider).envoyerTest();
    if (!mounted) return;
    setState(() => _testEnCours = false);
    switch (resultat) {
      case Succes():
        afficherMessage(
          context,
          'Notification de test envoyée : elle arrive dans quelques secondes.',
        );
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  Future<void> _basculerEmail(bool activer) async {
    setState(() => _emailEnCours = activer);
    final resultat = await ref.read(depotProfilProvider).modifierPreferenceEmail(activer);
    if (!mounted) return;
    setState(() => _emailEnCours = null);
    switch (resultat) {
      case Succes():
        ref.invalidate(preferenceEmailProvider);
        afficherMessage(
          context,
          activer ? 'Notifications par e-mail activées.' : 'Notifications par e-mail désactivées.',
        );
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.watch(preferenceEmailProvider);
    final valeurEmail = _emailEnCours ?? email.value ?? true;
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final valeurPush = _pushEnCours ?? _pushActif ?? utilisateur?.pushAcceptes ?? false;
    // Android seulement : l'iPhone attend la clé APNs du compte Apple de CNX 4.0.
    final pushPossible = pushDisponible && utilisateur != null;
    return _Carte(
      enfants: [
        Row(
          children: [
            const Expanded(child: Text('Notifications Push', style: _styleTitre)),
            Switch(
              value: valeurPush,
              activeTrackColor: CouleursCnx.primaire,
              onChanged: pushPossible && _pushEnCours == null
                  ? (activer) => _basculerPush(utilisateur.id, activer)
                  : null,
            ),
          ],
        ),
        Text(
          pushPossible
              ? 'Alertes sur ce téléphone, même quand CNX Link est fermée.'
              : 'Disponibles sur les téléphones Android.',
          style: _styleTexte,
        ),
        if (pushPossible && valeurPush) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _testEnCours ? null : _envoyerTest,
              style: TextButton.styleFrom(
                foregroundColor: CouleursCnx.primaire,
                padding: EdgeInsets.zero,
              ),
              icon: _testEnCours
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.notifications_active_outlined, size: 18),
              label: const Text(
                'Envoyer une notification de test',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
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
        const Text(
          'Messages de projet, requêtes, rendez-vous et mises à jour importantes.',
          style: _styleTexte,
        ),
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
                child: Text(
                  libelle,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: texte),
                ),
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
          const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else if (statut.hasError)
          TextButton(
            onPressed: () => ref.invalidate(doubleAuthentificationProvider),
            child: const Text('Réessayer'),
          )
        else if (activee)
          Row(
            children: [
              Expanded(
                child: _BoutonChanger(
                  libelle: 'Codes de récupération',
                  surAppui: () => ouvrirCodesRecuperation(context),
                ),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed: () => ouvrirDesactivationDoubleAuthentification(context),
                style: TextButton.styleFrom(
                  foregroundColor: CouleursCnx.erreur,
                  minimumSize: const Size(0, 44),
                ),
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
