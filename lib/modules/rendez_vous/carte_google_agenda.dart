import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_rendez_vous.dart';

// Dernière synchronisation Google Agenda du compte, gardée sur le téléphone.
final derniereSynchroGoogleProvider = FutureProvider.autoDispose.family<DateTime?, int>(
  (ref, idUtilisateur) => ref.read(preferencesLocalesProvider).derniereSynchroGoogle(idUtilisateur),
);

// Google Calendar comme sur le site : état de la connexion (adresse, dernière
// synchro), « Connecter Google Calendar » ou « Synchroniser », et « Déconnecter ».
class CarteGoogleAgenda extends ConsumerStatefulWidget {
  const CarteGoogleAgenda({super.key, required this.idUtilisateur});

  final int idUtilisateur;

  @override
  ConsumerState<CarteGoogleAgenda> createState() => _CarteGoogleAgendaState();
}

class _CarteGoogleAgendaState extends ConsumerState<CarteGoogleAgenda> with WidgetsBindingObserver {
  bool _enCours = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Au retour de la page Google, on relit l'état de la connexion.
  @override
  void didChangeAppLifecycleState(AppLifecycleState etat) {
    if (etat == AppLifecycleState.resumed) ref.invalidate(statutGoogleAgendaProvider);
  }

  Future<void> _connecter() async {
    setState(() => _enCours = true);
    final resultat = await ref.read(depotRendezVousProvider).adresseConnexionGoogle();
    final adresse = resultat is Succes<String> ? Uri.tryParse(resultat.donnee) : null;
    final ouvert = adresse != null && await launchUrl(adresse, mode: LaunchMode.inAppBrowserView);
    if (!mounted) return;
    setState(() => _enCours = false);
    if (!ouvert) {
      afficherMessage(
        context,
        resultat is Echec<String>
            ? resultat.erreur.message
            : 'Connexion à Google Calendar impossible pour le moment.',
        erreur: true,
      );
    }
  }

  Future<void> _synchroniser() async {
    setState(() => _enCours = true);
    final resultat = await ref.read(depotRendezVousProvider).relireGoogleAgenda();
    if (resultat is Succes) {
      await ref
          .read(preferencesLocalesProvider)
          .enregistrerSynchroGoogle(widget.idUtilisateur, DateTime.now());
    }
    if (!mounted) return;
    setState(() => _enCours = false);
    ref.invalidate(derniereSynchroGoogleProvider(widget.idUtilisateur));
    if (resultat case Echec(:final erreur)) {
      afficherMessage(context, erreur.message, erreur: true);
    } else {
      afficherMessage(context, 'Google Calendar synchronisé.');
    }
  }

  Future<void> _deconnecter() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (contexte) => AlertDialog(
        title: const Text('Déconnecter Google Calendar ?'),
        content: const Text(
          'Vos événements Google ne s’afficheront plus dans le calendrier des '
          'rendez-vous, et vous ne pourrez plus créer de lien Google Meet tant que '
          'vous ne l’aurez pas reconnecté.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(contexte, false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(contexte, true),
            style: TextButton.styleFrom(foregroundColor: CouleursCnx.erreur),
            child: const Text('Déconnecter'),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) return;
    setState(() => _enCours = true);
    final resultat = await ref.read(depotRendezVousProvider).deconnecterGoogleAgenda();
    if (!mounted) return;
    setState(() => _enCours = false);
    ref.invalidate(statutGoogleAgendaProvider);
    if (resultat case Echec(:final erreur)) {
      afficherMessage(context, erreur.message, erreur: true);
    } else {
      afficherMessage(context, 'Google Calendar déconnecté.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final statut = ref.watch(statutGoogleAgendaProvider).value;
    if (statut == null) return const SizedBox.shrink();
    final synchro = ref.watch(derniereSynchroGoogleProvider(widget.idUtilisateur)).value;
    final connecte = statut.connecte;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0x14111928), blurRadius: 14, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: _EtatConnexion(
              connecte: connecte,
              email: statut.email,
              synchro: connecte
                  ? (synchro == null
                        ? 'Pas encore synchronisé'
                        : 'Dernière synchro : ${FormatCnx.depuis(synchro)}')
                  : null,
            ),
          ),
          _BoutonAgenda(
            libelle: connecte ? 'Synchroniser' : 'Connecter Google Calendar',
            icone: connecte ? Icons.sync_rounded : Icons.add_link_rounded,
            enCours: _enCours,
            surAppui: _enCours ? null : (connecte ? _synchroniser : _connecter),
          ),
          if (connecte)
            _BoutonAgenda(
              libelle: 'Déconnecter',
              icone: Icons.link_off_rounded,
              danger: true,
              surAppui: _enCours ? null : _deconnecter,
            ),
        ],
      ),
    );
  }
}

// Logo agenda, « Connecté — adresse » ou « Google Calendar non connecté »,
// et la dernière synchro dessous.
class _EtatConnexion extends StatelessWidget {
  const _EtatConnexion({required this.connecte, this.email, this.synchro});

  final bool connecte;
  final String? email;
  final String? synchro;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: connecte ? CouleursCnx.primaireClair : const Color(0xFFF1F3F5),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.event_available_rounded,
            size: 20,
            color: connecte ? CouleursCnx.primaire : CouleursCnx.texteSecondaire,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                connecte
                    ? 'Connecté${email == null ? '' : ' — $email'}'
                    : 'Google Calendar non connecté',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
              ),
              if (synchro != null)
                Text(
                  synchro!,
                  style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BoutonAgenda extends StatelessWidget {
  const _BoutonAgenda({
    required this.libelle,
    required this.icone,
    required this.surAppui,
    this.enCours = false,
    this.danger = false,
  });

  final String libelle;
  final IconData icone;
  final VoidCallback? surAppui;
  final bool enCours;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final couleur = danger ? CouleursCnx.erreur : CouleursCnx.primaire;
    // Icône seule ; le nom reste en info-bulle (appui long) et pour l'accessibilité.
    return IconButton.outlined(
      tooltip: libelle,
      onPressed: surAppui,
      style: IconButton.styleFrom(
        foregroundColor: couleur,
        side: BorderSide(color: couleur.withValues(alpha: 0.35)),
        fixedSize: const Size(42, 42),
      ),
      icon: enCours
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: couleur),
            )
          : Icon(icone, size: 20),
    );
  }
}
