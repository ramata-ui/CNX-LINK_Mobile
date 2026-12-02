import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
import 'widgets/elements_parametres.dart';

// Notifications & sécurité (maquette « 29 »), mêmes réglages que le site : cartes
// Notifications (push avec la notification de test, e-mail), Sécurité (mot de
// passe, adresse e-mail, double authentification, codes de récupération) et Mon
// compte (statut, dernière connexion). Pas de bouton « Enregistrer » : chaque
// interrupteur s'enregistre tout de suite, comme sur le site.
class EcranParametres extends ConsumerWidget {
  const EcranParametres({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      body: Column(
        children: [
          const Entete(titre: 'Notifications & sécurité', avecRetour: true),
          Expanded(
            child: utilisateur == null
                ? const AffichageChargement(forme: FormeSquelette.fiche)
                : RefreshIndicator(
                    color: CouleursCnx.primaire,
                    onRefresh: () async {
                      ref.invalidate(preferenceEmailProvider);
                      ref.invalidate(doubleAuthentificationProvider);
                      await ref.read(utilisateurConnecteProvider.notifier).recharger();
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      children: [
                        const TitreSectionParametres('Notifications'),
                        const CibleVisite(nom: 'parametres-notifications', child: _Notifications()),
                        const TitreSectionParametres('Sécurité'),
                        CibleVisite(
                          nom: 'parametres-securite',
                          child: _Securite(utilisateur: utilisateur),
                        ),
                        const TitreSectionParametres('Mon compte'),
                        _MonCompte(utilisateur: utilisateur),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ----- Notifications -----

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

    return CarteParametres(
      lignes: [
        LigneParametre(
          icone: Icons.phone_android_rounded,
          titre: 'Notifications push',
          precision: Text(
            pushPossible
                ? 'Alertes sur ce téléphone, même appli fermée'
                : 'Disponibles sur les téléphones Android',
          ),
          droite: InterrupteurParametre(
            valeur: valeurPush,
            enCours: _pushEnCours != null,
            surChangement: pushPossible
                ? (activer) => _basculerPush(utilisateur.id, activer)
                : null,
          ),
          dessous: pushPossible && valeurPush
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: _testEnCours ? null : _envoyerTest,
                    style: TextButton.styleFrom(
                      foregroundColor: CouleursCnx.primaire,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 36),
                    ),
                    child: Text(
                      _testEnCours ? 'Envoi…' : 'Envoyer une notification de test',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                )
              : null,
        ),
        LigneParametre(
          icone: Icons.mail_outline_rounded,
          titre: 'Notifications e-mail',
          precision: const Text('Projets, requêtes, rendez-vous et mises à jour importantes'),
          droite: InterrupteurParametre(
            valeur: valeurEmail,
            enCours: _emailEnCours != null,
            surChangement: email.hasValue ? _basculerEmail : null,
          ),
        ),
      ],
    );
  }
}

// ----- Sécurité -----

class _Securite extends ConsumerWidget {
  const _Securite({required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = utilisateur;
    final statut = ref.watch(doubleAuthentificationProvider);
    final activee = statut.value?.activee ?? false;
    final enAttente = statut.value?.enAttenteConfirmation ?? false;

    // Interrupteur de la double authentification : l'allumer ouvre l'activation
    // (QR code puis code), l'éteindre demande le mot de passe.
    void basculerDoubleAuthentification(bool activer) => activer
        ? ouvrirActivationDoubleAuthentification(context, reprise: enAttente)
        : ouvrirDesactivationDoubleAuthentification(context);

    return CarteParametres(
      lignes: [
        LigneParametre(
          icone: Icons.lock_outline_rounded,
          titre: 'Mot de passe',
          precision: Text(
            u.motDePasseModifieLe == null
                ? 'Jamais modifié'
                : 'Modifié le ${FormatCnx.dateLongue(u.motDePasseModifieLe!)}',
          ),
          droite: const FlecheParametre(),
          surAppui: () => ouvrirChangementMotDePasse(context),
        ),
        LigneParametre(
          icone: Icons.alternate_email_rounded,
          titre: 'Adresse e-mail',
          precision: Text(u.email, maxLines: 1, overflow: TextOverflow.ellipsis),
          droite: const FlecheParametre(),
          surAppui: () => ouvrirChangementEmail(context, u.email),
        ),
        LigneParametre(
          icone: Icons.verified_user_outlined,
          titre: 'Double authentification',
          precision: statut.hasError
              ? GestureDetector(
                  onTap: () => ref.invalidate(doubleAuthentificationProvider),
                  child: const Text(
                    'Statut indisponible · Réessayer',
                    style: TextStyle(color: CouleursCnx.erreur),
                  ),
                )
              : Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: activee
                            ? 'Activée'
                            : enAttente
                            ? 'Activation à terminer'
                            : 'Désactivée',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: activee ? const Color(0xFF077A44) : CouleursCnx.erreur,
                        ),
                      ),
                      TextSpan(
                        text: activee ? ' · code à chaque connexion' : ' · code à usage unique',
                      ),
                    ],
                  ),
                ),
          droite: InterrupteurParametre(
            valeur: activee,
            enCours: statut.isLoading && !statut.hasValue,
            surChangement: statut.hasValue ? basculerDoubleAuthentification : null,
          ),
        ),
        if (activee)
          LigneParametre(
            icone: Icons.key_outlined,
            titre: 'Codes de récupération',
            precision: const Text('Voir ou régénérer les 8 codes'),
            droite: const FlecheParametre(),
            surAppui: () => ouvrirCodesRecuperation(context),
          ),
      ],
    );
  }
}

// ----- Mon compte -----

class _MonCompte extends StatelessWidget {
  const _MonCompte({required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context) {
    final u = utilisateur;
    final connexion = u.derniereConnexion;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _Valeur(
              libelle: 'Statut du compte',
              valeur: u.estActif ? 'Actif' : 'Inactif',
              couleur: u.estActif ? const Color(0xFF077A44) : CouleursCnx.erreur,
            ),
          ),
          if (connexion != null)
            Expanded(
              flex: 3,
              child: _Valeur(
                libelle: 'Dernière connexion',
                valeur: '${FormatCnx.dateLongue(connexion)} à ${FormatCnx.heure(connexion)}',
              ),
            ),
        ],
      ),
    );
  }
}

class _Valeur extends StatelessWidget {
  const _Valeur({required this.libelle, required this.valeur, this.couleur = CouleursCnx.texte});

  final String libelle;
  final String valeur;
  final Color couleur;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(libelle, style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire)),
      Text(
        valeur,
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: couleur),
      ),
    ],
  );
}
