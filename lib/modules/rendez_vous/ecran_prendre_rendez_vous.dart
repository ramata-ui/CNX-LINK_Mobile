import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../composants/boutons.dart';
import '../../composants/champ_texte.dart';
import '../../composants/entete.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/depot_pipeline.dart';
import 'choix_visio.dart';
import 'depot_rendez_vous.dart';
import 'modeles_rendez_vous.dart';
import 'pastille_choix.dart';
import 'regles_rendez_vous.dart';
import 'selecteur_creneau.dart';

// Demande de rendez-vous d'un client, comme la fenêtre « Prendre un rendez-vous » du
// site web : titre, description, lieu (visio CNX-LINK ou présentiel avec adresse),
// créneau par fenêtres de deux semaines et rappels pour un rendez-vous à 24 h ou
// plus. Sans invités : le cabinet approuve la demande en fixant la date. Depuis la
// fiche d'un projet, la demande lui est rattachée.
class EcranPrendreRendezVous extends ConsumerStatefulWidget {
  const EcranPrendreRendezVous({super.key, this.idProjet, this.idReferent});

  final int? idProjet;

  // Référent du projet : ses créneaux sont proposés en priorité (repli serveur sur le pool partagé).
  final int? idReferent;

  @override
  ConsumerState<EcranPrendreRendezVous> createState() => _EcranPrendreRendezVousState();
}

class _EcranPrendreRendezVousState extends ConsumerState<EcranPrendreRendezVous>
    with WidgetsBindingObserver {
  static const _nombreJours = 14;

  final _titre = TextEditingController();
  final _description = TextEditingController();
  final _adresse = TextEditingController();
  bool _enLigne = true;
  String _outilVisio = 'livekit';
  bool _connexionGoogleEnCours = false;
  DateTime _debutFenetre = DateUtils.dateOnly(DateTime.now());
  InstanceCreneau? _creneau;
  List<int> _rappels = List.of(rappelsParDefaut);
  bool _envoiEnCours = false;
  bool _touche = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Depuis un projet, le titre reprend son nom, comme sur le site web.
    final idProjet = widget.idProjet;
    if (idProjet != null) {
      final nom = ref.read(affaireProvider(idProjet)).value?.nom;
      if (nom != null) _titre.text = 'Rendez-vous — $nom';
    }
    for (final controleur in [_titre, _adresse]) {
      controleur.addListener(() {
        if (_touche) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _titre.dispose();
    _description.dispose();
    _adresse.dispose();
    super.dispose();
  }

  // Retour dans l'appli après la connexion Google dans le navigateur : on relit l'état.
  @override
  void didChangeAppLifecycleState(AppLifecycleState etat) {
    if (etat != AppLifecycleState.resumed) return;
    ref.invalidate(googleAgendaConnecteProvider);
    if (_connexionGoogleEnCours) setState(() => _connexionGoogleEnCours = false);
  }

  // Ouvre la page Google de connexion de l'agenda dans un onglet par-dessus
  // l'appli (pas dans Chrome) : en le fermant, on revient sur le formulaire et
  // le statut est relu. L'API renvoie vers le site après la connexion, faute
  // d'adresse de retour vers l'appli.
  Future<void> _connecterGoogle() async {
    setState(() => _connexionGoogleEnCours = true);
    final resultat = await ref.read(depotRendezVousProvider).adresseConnexionGoogle();
    if (!mounted) return;
    final adresse = resultat is Succes<String> ? Uri.tryParse(resultat.donnee) : null;
    final ouvert =
        adresse != null && await launchUrl(adresse, mode: LaunchMode.inAppBrowserView);
    if (!mounted) return;
    if (!ouvert) {
      setState(() => _connexionGoogleEnCours = false);
      afficherMessage(
        context,
        'Connexion à Google Calendar impossible pour le moment. Réessayez dans un instant.',
        erreur: true,
      );
    }
  }

  // Outil réellement envoyé : Google Meet seulement si l'agenda est connecté.
  String _outilEffectif(bool agendaConnecte) => agendaConnecte ? _outilVisio : 'livekit';

  bool _meetIndisponible({required bool agendaConnecte, required Map<int, bool>? agendas}) =>
      estMeetIndisponible(
        enLigne: _enLigne,
        outilVisio: _outilEffectif(agendaConnecte),
        idOrganisateur: _creneau?.idOrganisateur,
        agendas: agendas,
      );

  Future<void> _envoyer() async {
    setState(() => _touche = true);
    final creneau = _creneau;
    final agendaConnecte = ref.read(googleAgendaConnecteProvider).value ?? false;
    final meetIndisponible = _meetIndisponible(
      agendaConnecte: agendaConnecte,
      agendas: ref.read(agendasOrganisateursProvider).value,
    );
    if (_titre.text.trim().isEmpty ||
        creneau == null ||
        (!_enLigne && _adresse.text.trim().isEmpty) ||
        meetIndisponible ||
        _envoiEnCours) {
      return;
    }

    setState(() {
      _envoiEnCours = true;
      _erreur = null;
    });
    final resultat = await ref
        .read(depotRendezVousProvider)
        .demander(
          titre: _titre.text,
          description: _description.text,
          creneau: creneau,
          enLigne: _enLigne,
          adresse: _adresse.text,
          rappels: sontRappelsPermis(creneau.debut) ? _rappels : const [],
          outilVisio: _outilEffectif(agendaConnecte),
          idProjet: widget.idProjet,
        );
    if (!mounted) return;
    setState(() => _envoiEnCours = false);
    switch (resultat) {
      case Succes():
        ref.invalidate(rendezVousProvider);
        if (widget.idProjet != null) ref.invalidate(rendezVousProjetProvider(widget.idProjet!));
        afficherMessage(context, "Demande envoyée : en attente d'approbation par le cabinet.");
        context.pop();
      case Echec(:final erreur):
        setState(() => _erreur = erreur.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final agendaConnecte = ref.watch(googleAgendaConnecteProvider).value ?? false;
    final agendas = ref.watch(agendasOrganisateursProvider).value;
    final peutConnecterGoogle =
        ref.watch(utilisateurConnecteProvider).value?.peut('client.appointments.calendar-sync') ??
        false;
    String? requis(bool manquant, String message) => _touche && manquant ? message : null;
    const espace = SizedBox(height: 16);
    const styleLibelle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: CouleursCnx.texteCorps,
    );

    return Scaffold(
      backgroundColor: CouleursCnx.surface,
      body: Column(
        children: [
          const Entete(
            titre: 'Prendre un rendez-vous',
            avecRetour: true,
            afficherNotifications: false,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                ChampTexte(
                  libelle: 'Titre',
                  indication: "Ex. Présentation de l'offre",
                  controleur: _titre,
                  erreur: requis(_titre.text.trim().isEmpty, 'Le titre est obligatoire.'),
                ),
                espace,
                ChampTexte(
                  libelle: 'Description (optionnelle)',
                  controleur: _description,
                  lignes: 3,
                ),
                espace,
                const Text('Lieu', style: styleLibelle),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    PastilleChoix(
                      libelle: 'En ligne',
                      choisie: _enLigne,
                      surAppui: () => setState(() => _enLigne = true),
                    ),
                    PastilleChoix(
                      libelle: 'Présentiel',
                      choisie: !_enLigne,
                      surAppui: () => setState(() => _enLigne = false),
                    ),
                  ],
                ),
                if (_enLigne) ...[
                  const SizedBox(height: 12),
                  const Text('Outil de visio', style: styleLibelle),
                  const SizedBox(height: 8),
                  ChoixVisio(
                    outil: _outilVisio,
                    agendaConnecte: agendaConnecte,
                    peutConnecter: peutConnecterGoogle,
                    connexionEnCours: _connexionGoogleEnCours,
                    meetIndisponible: _meetIndisponible(
                      agendaConnecte: agendaConnecte,
                      agendas: agendas,
                    ),
                    surChoix: (outil) => setState(() => _outilVisio = outil),
                    surConnecter: _connecterGoogle,
                  ),
                ],
                if (!_enLigne) ...[
                  const SizedBox(height: 10),
                  ChampTexte(
                    libelle: 'Adresse',
                    indication: 'Adresse du rendez-vous',
                    controleur: _adresse,
                    erreur: requis(
                      _adresse.text.trim().isEmpty,
                      "L'adresse est obligatoire pour un rendez-vous en présentiel.",
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                SelecteurCreneau(
                  idOrganisateur: widget.idReferent,
                  debutFenetre: _debutFenetre,
                  nombreJours: _nombreJours,
                  selection: _creneau,
                  surFenetre: (debut) => setState(() => _debutFenetre = debut),
                  surChoix: (creneau) => setState(() => _creneau = creneau),
                ),
                if (_touche && _creneau == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'Sélectionnez un créneau.',
                      style: TextStyle(fontSize: 12, color: CouleursCnx.erreur),
                    ),
                  ),
                if (sontRappelsPermis(_creneau?.debut)) ...[
                  espace,
                  const Text('Rappels par e-mail', style: styleLibelle),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final minutes in rappelsRapides)
                        PastilleChoix(
                          libelle: libelleRappel(minutes),
                          choisie: _rappels.contains(minutes),
                          surAppui: () => setState(() {
                            _rappels = _rappels.contains(minutes)
                                ? _rappels.where((m) => m != minutes).toList()
                                : [..._rappels, minutes];
                          }),
                        ),
                    ],
                  ),
                ],
                if (_erreur != null) ...[espace, BandeauErreur(_erreur!)],
              ],
            ),
          ),
          // Bouton d'envoi fixé en bas, comme sur la maquette.
          Container(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
            decoration: const BoxDecoration(
              color: CouleursCnx.surface,
              border: Border(top: BorderSide(color: Color(0xFFEEF0F2))),
            ),
            child: BoutonPrincipal(
              libelle: 'Envoyer la demande',
              enChargement: _envoiEnCours,
              surAppui: _envoyer,
            ),
          ),
        ],
      ),
    );
  }
}
