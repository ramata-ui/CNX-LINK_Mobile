import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:livekit_client/livekit_client.dart';

import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import 'actions_animateur_visio.dart';
import 'barre_commandes_visio.dart';
import 'depot_rendez_vous.dart';
import 'discussion_visio.dart';
import 'feuille_participants_visio.dart';
import 'fin_visio.dart';
import 'modeles_rendez_vous.dart';
import 'partage_ecran_visio.dart';
import 'reactions_visio.dart';
import 'regles_visio.dart';
import 'scene_visio.dart';

// Salle de visio CNX-LINK d'un rendez-vous. Comme sur le site web, l'API donne un
// jeton (POST /appointments/{id}/livekit-token) et le téléphone se connecte
// directement au serveur LiveKit : l'API ne relaie jamais le son ni l'image.
// Caméra frontale et micro activés à l'entrée ; une caméra ou un micro
// indisponible n'empêche pas d'entrer dans la réunion.
// Affichage comme un appel vidéo de messagerie (scene_visio.dart), avec les
// fonctions du site : discussion, réactions, partage d'écran, participants et
// actions de l'animateur (actions_animateur_visio.dart), enregistrement,
// compte à rebours et prolongation, écran de fin selon la raison.
class EcranSalleVisio extends ConsumerStatefulWidget {
  const EcranSalleVisio({super.key, required this.idRendezVous});

  final int idRendezVous;

  @override
  ConsumerState<EcranSalleVisio> createState() => _EcranSalleVisioState();
}

class _EcranSalleVisioState extends ConsumerState<EcranSalleVisio>
    with ActionsAnimateurVisio<EcranSalleVisio> {
  final _salle = Room(roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true));
  final _messages = ValueNotifier<List<MessageVisio>>(const []);
  final _coAnimateur = ValueNotifier<int?>(null);
  final _reactionsRecentes = <String, DateTime>{};
  EventsListener<RoomEvent>? _ecoute;
  Timer? _chrono;
  DateTime? _debut;
  DateTime? _finProlongee;
  FinVisio? _fin;
  bool _connexionEnCours = true;
  bool _quittee = false;
  bool _discussionOuverte = false;
  bool _reactionsOuvertes = false;
  bool _delegationRecue = false;
  bool _coupeParMoi = false;
  bool _ecranPartage = false;
  int _nonLus = 0;
  List<ReactionVisio> _reactions = const [];
  String? _erreur;
  String? _avertissement;
  CameraPosition _camera = CameraPosition.front;
  // Son sur le haut-parleur par défaut, comme un appel vidéo.
  bool _hautParleur = true;

  // --- Ce que les actions de l'animateur lisent. ---
  @override
  Room get salle => _salle;
  @override
  int get idRendezVous => widget.idRendezVous;
  @override
  RendezVous? get rendezVous => ref.read(detailRendezVousProvider(widget.idRendezVous)).value;
  @override
  AnnuaireRendezVous get annuaire =>
      ref.read(annuaireRendezVousProvider).value ?? AnnuaireRendezVous.vide;
  @override
  ValueNotifier<int?> get coAnimateur => _coAnimateur;
  int? get _idUtilisateur => ref.read(utilisateurConnecteProvider).value?.id;

  // Nom affiché : celui du jeton, sinon l'annuaire, sinon « Invité ».
  @override
  String nomParticipant(Participant participant) {
    if (participant.name.trim().isNotEmpty) return participant.name;
    final id = int.tryParse(participant.identity);
    return (id == null ? null : annuaire.personnes[id]?.nom) ?? 'Invité';
  }

  @override
  void quandFinProlongee(DateTime fin) => setState(() => _finProlongee = fin);

  @override
  void initState() {
    super.initState();
    _salle.addListener(_rafraichir);
    // Co-animateur du rendez-vous, tant qu'aucune délégation n'est arrivée en direct.
    ref.listenManual(detailRendezVousProvider(widget.idRendezVous), (_, suivant) {
      if (!_delegationRecue) _coAnimateur.value = suivant.value?.idCoAnimateur;
    }, fireImmediately: true);
    _ecouter();
    _entrer();
  }

  void _rafraichir() {
    if (mounted) setState(() {});
  }

  void _signaler(String texte) {
    if (mounted) afficherMessage(context, texte);
  }

  // Événements de la salle et canaux partagés avec le site (discussion,
  // réactions, délégation, nouvelle heure de fin).
  void _ecouter() {
    _ecoute = _salle.createListener()
      ..on<RoomDisconnectedEvent>(_quandDeconnecte)
      ..on<ParticipantConnectedEvent>(
        (e) => _signaler('${nomParticipant(e.participant)} a rejoint la salle'),
      )
      ..on<ParticipantDisconnectedEvent>(
        (e) => _signaler('${nomParticipant(e.participant)} a quitté la salle'),
      )
      ..on<TrackMutedEvent>((e) {
        if (e.participant is LocalParticipant &&
            e.publication.source == TrackSource.microphone &&
            !_coupeParMoi) {
          _signaler("L'organisateur a coupé votre micro.");
        }
      })
      ..on<RoomRecordingStatusChanged>((e) {
        if (!mounted) return;
        setState(() {
          enregistre = e.activeRecording;
          if (!e.activeRecording) idEnregistrement = null;
        });
      })
      ..on<LocalTrackUnpublishedEvent>((e) {
        if (e.publication.source == TrackSource.screenShareVideo && mounted) {
          setState(() => _ecranPartage = false);
          arreterServicePartage();
        }
      })
      ..on<DataReceivedEvent>((e) {
        final texte = utf8.decode(e.data, allowMalformed: true);
        switch (e.topic) {
          case sujetFinVisio:
            final fin = DateTime.tryParse(texte);
            if (fin != null && mounted) setState(() => _finProlongee = fin.toLocal());
          case sujetAnimationVisio:
            _appliquerDelegation(texte);
          case sujetReactionVisio:
            final p = e.participant;
            if (p != null) _reactionDistante(p.identity, texte, nomParticipant(p));
        }
      });
    // Seuls les messages des autres arrivent ici : les miens sont ajoutés à l'envoi.
    _salle.registerTextStreamHandler(sujetDiscussionVisio, (lecteur, identite) async {
      final texte = await lecteur.readAll();
      if (!mounted) return;
      final auteur = _salle.remoteParticipants[identite];
      _messages.value = [
        ..._messages.value,
        (
          id: '$identite-${DateTime.now().microsecondsSinceEpoch}',
          nom: auteur == null ? 'Invité' : nomParticipant(auteur),
          texte: texte,
          estDeMoi: false,
        ),
      ];
      if (!_discussionOuverte) setState(() => _nonLus++);
    });
    _salle.registerTextStreamHandler(sujetAnimationVisio, (lecteur, _) async {
      _appliquerDelegation(await lecteur.readAll());
    });
    _salle.registerTextStreamHandler(sujetReactionVisio, (lecteur, identite) async {
      final emoji = await lecteur.readAll();
      final auteur = _salle.remoteParticipants[identite];
      _reactionDistante(identite, emoji, auteur == null ? 'Invité' : nomParticipant(auteur));
    });
  }

  void _quandDeconnecte(RoomDisconnectedEvent e) {
    if (!mounted || _quittee) return;
    switch (e.reason) {
      case DisconnectReason.participantRemoved:
        _sortirSansDeconnecter(FinVisio.exclu);
      case DisconnectReason.roomDeleted:
        _sortirSansDeconnecter(FinVisio.termineeParHote);
      case DisconnectReason.clientInitiated:
        break;
      default:
        setState(() => _erreur = 'La connexion à la visio a été interrompue.');
    }
  }

  void _appliquerDelegation(String brut) {
    final id = brut.isEmpty ? null : int.tryParse(brut);
    if (brut.isNotEmpty && id == null) return;
    final avant = _coAnimateur.value;
    _delegationRecue = true;
    _coAnimateur.value = id;
    if (derniereDelegation == brut) return;
    derniereDelegation = brut;
    final moi = _idUtilisateur;
    if (moi != null && id == moi) {
      _signaler(
        "L'organisateur vous a donné les droits d'animation : vous pouvez couper un micro, "
        'retirer un participant ou terminer la réunion.',
      );
    } else if (id == null && moi != null && avant == moi) {
      _signaler("L'organisateur vous a retiré les droits d'animation.");
    }
    ref.invalidate(detailRendezVousProvider(widget.idRendezVous));
  }

  void _afficherReaction(String emoji, String nom) {
    final id = '${DateTime.now().microsecondsSinceEpoch}';
    setState(() {
      final gardees = _reactions.length > 3
          ? _reactions.sublist(_reactions.length - 3)
          : _reactions;
      _reactions = [...gardees, (id: id, emoji: emoji, nom: nom)];
    });
    Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _reactions = _reactions.where((r) => r.id != id).toList());
    });
  }

  // Une réaction arrive par deux canaux (données et texte) : la seconde copie est ignorée.
  void _reactionDistante(String identite, String emoji, String nom) {
    if (!mounted || !reactionsVisio.contains(emoji)) return;
    final maintenant = DateTime.now();
    _reactionsRecentes.removeWhere((_, vu) => maintenant.difference(vu).inSeconds >= 2);
    final cle = '$identite|$emoji';
    if (_reactionsRecentes.containsKey(cle)) return;
    _reactionsRecentes[cle] = maintenant;
    _afficherReaction(emoji, nom);
  }

  Future<void> _reagir(String emoji) async {
    setState(() => _reactionsOuvertes = false);
    _afficherReaction(emoji, 'Vous');
    final local = _salle.localParticipant;
    if (local == null) return;
    await Future.wait(
      [
        local.publishData(utf8.encode(emoji), reliable: true, topic: sujetReactionVisio),
        local.sendText(emoji, options: SendTextOptions(topic: sujetReactionVisio)),
      ].map((f) => f.catchError((_) => null)),
    );
  }

  Future<void> _entrer() async {
    final resultat = await ref.read(depotRendezVousProvider).jetonSalle(widget.idRendezVous);
    if (!mounted) return;
    switch (resultat) {
      case Echec(:final erreur):
        setState(() {
          _connexionEnCours = false;
          _erreur = erreur.message;
        });
        return;
      case Succes(donnee: final acces):
        try {
          await _salle.connect(acces.adresse, acces.jeton);
        } catch (_) {
          if (!mounted) return;
          setState(() {
            _connexionEnCours = false;
            _erreur =
                'Le serveur de visio ne répond pas (réseau lent, VPN ou pare-feu). Vérifiez votre connexion puis réessayez.';
          });
          return;
        }
    }
    if (!mounted) return;
    setState(() {
      _connexionEnCours = false;
      _debut = DateTime.now();
      enregistre = _salle.isRecording;
    });
    _chrono = Timer.periodic(const Duration(seconds: 1), (_) => _chaqueSeconde());
    try {
      await AudioManager.instance.setSpeakerOutputPreferred(true);
    } catch (_) {
      // Sans réglage possible, le téléphone garde sa sortie habituelle.
    }
    final manquants = <String>[];
    try {
      await _salle.localParticipant?.setMicrophoneEnabled(true);
    } catch (_) {
      manquants.add('micro');
    }
    try {
      await _salle.localParticipant?.setCameraEnabled(true);
    } catch (_) {
      manquants.add('caméra');
    }
    if (manquants.isNotEmpty && mounted) {
      setState(
        () => _avertissement =
            'Vous êtes dans la réunion sans ${manquants.join(' ni ')} : autorisez-les dans les réglages du téléphone.',
      );
    }
  }

  // Heure de fin : celle du rendez-vous, ou la fin prolongée reçue en direct.
  DateTime? get _heureFin {
    final prevue = ref.read(detailRendezVousProvider(widget.idRendezVous)).value?.fin;
    final prolongee = _finProlongee;
    if (prevue == null) return prolongee;
    if (prolongee == null) return prevue;
    return prolongee.isAfter(prevue) ? prolongee : prevue;
  }

  // Durée affichée, et sortie de tout le monde à l'heure de fin.
  void _chaqueSeconde() {
    final fin = _heureFin;
    if (_fin == null && fin != null && !DateTime.now().isBefore(fin)) {
      _sortir(FinVisio.heureAtteinte);
      return;
    }
    _rafraichir();
  }

  @override
  void sortir(FinVisio fin) => _sortir(fin);

  Future<void> _sortir(FinVisio fin) async {
    _quittee = true;
    await _salle.disconnect();
    if (!mounted) return;
    if (fin == FinVisio.quittee) {
      context.pop();
    } else {
      _sortirSansDeconnecter(fin);
    }
  }

  void _sortirSansDeconnecter(FinVisio fin) {
    _quittee = true;
    _chrono?.cancel();
    arreterServicePartage();
    setState(() => _fin = fin);
  }

  // Raccrocher : « Quitter », et pour qui anime « Terminer pour tous », ou rester.
  Future<void> _demanderSortie(DroitsSalleVisio droits) async {
    final choix = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF1F2C34),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (contexte) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.call_end_rounded, color: Color(0xFFEA0038)),
              title: const Text('Quitter la réunion', style: TextStyle(color: Colors.white)),
              subtitle: const Text(
                'Les autres participants restent.',
                style: TextStyle(color: Colors.white60),
              ),
              onTap: () => Navigator.pop(contexte, 'quitter'),
            ),
            if (droits.peutAnimer)
              ListTile(
                leading: const Icon(Icons.stop_circle_outlined, color: Color(0xFFEA0038)),
                title: const Text('Terminer pour tous', style: TextStyle(color: Colors.white)),
                subtitle: const Text(
                  'Tous les participants sortiront de la salle.',
                  style: TextStyle(color: Colors.white60),
                ),
                onTap: () => Navigator.pop(contexte, 'terminer'),
              ),
            ListTile(
              leading: const Icon(Icons.close_rounded, color: Colors.white70),
              title: const Text('Rester', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(contexte),
            ),
          ],
        ),
      ),
    );
    if (choix == 'quitter') await _sortir(FinVisio.quittee);
    if (choix == 'terminer') await terminerPourTous();
  }

  Future<void> _basculerMicro() async {
    final local = _salle.localParticipant;
    if (local == null) return;
    _coupeParMoi = true;
    try {
      await local.setMicrophoneEnabled(!local.isMicrophoneEnabled());
    } catch (_) {
      if (mounted) setState(() => _avertissement = "Impossible d'activer votre micro.");
    } finally {
      Timer(const Duration(seconds: 1), () => _coupeParMoi = false);
    }
  }

  Future<void> _basculerCamera() async {
    final local = _salle.localParticipant;
    if (local == null) return;
    try {
      await local.setCameraEnabled(!local.isCameraEnabled());
    } catch (_) {
      if (mounted) setState(() => _avertissement = "Impossible d'activer votre caméra.");
    }
  }

  Future<void> _basculerHautParleur() async {
    final suivant = !_hautParleur;
    try {
      await AudioManager.instance.setSpeakerOutputPreferred(suivant);
      if (mounted) setState(() => _hautParleur = suivant);
    } catch (_) {
      if (mounted) setState(() => _avertissement = 'Impossible de changer la sortie du son.');
    }
  }

  Future<void> _retournerCamera() async {
    final piste = _salle.localParticipant?.videoTrackPublications
        .where((p) => p.source == TrackSource.camera)
        .firstOrNull
        ?.track;
    if (piste is! LocalVideoTrack) return;
    final suivante = _camera == CameraPosition.front ? CameraPosition.back : CameraPosition.front;
    try {
      await piste.setCameraPosition(suivante);
      setState(() => _camera = suivante);
    } catch (_) {
      setState(() => _avertissement = 'Impossible de changer de caméra.');
    }
  }

  Future<void> _basculerEcran() async {
    final local = _salle.localParticipant;
    if (local == null) return;
    final suivant = !_ecranPartage;
    final erreur = await basculerPartageEcran(local, suivant);
    if (!mounted) return;
    if (erreur != null) {
      if (erreur.isNotEmpty) afficherMessage(context, erreur, erreur: true);
      return;
    }
    setState(() => _ecranPartage = suivant);
  }

  // Envoi sur le sujet « chat », comme le site ; faux si l'envoi échoue.
  Future<bool> _envoyerMessage(String texte) async {
    final local = _salle.localParticipant;
    if (local == null) return false;
    try {
      await local.sendText(texte, options: SendTextOptions(topic: sujetDiscussionVisio));
    } catch (_) {
      if (mounted) {
        afficherMessage(context, "Impossible d'envoyer ce message, réessayez.", erreur: true);
      }
      return false;
    }
    _messages.value = [
      ..._messages.value,
      (
        id: 'moi-${DateTime.now().microsecondsSinceEpoch}',
        nom: 'Vous',
        texte: texte,
        estDeMoi: true,
      ),
    ];
    return true;
  }

  Future<void> _ouvrirDiscussion() async {
    setState(() {
      _discussionOuverte = true;
      _nonLus = 0;
    });
    await ouvrirDiscussionVisio(context, messages: _messages, surEnvoi: _envoyerMessage);
    if (mounted) setState(() => _discussionOuverte = false);
  }

  // Invités attendus : ni déclinés, ni moi, ni déjà dans la salle (comme le site).
  List<String> _invitesAttendus() {
    final r = rendezVous;
    if (r == null) return const [];
    String normal(String? t) => (t ?? '').trim().toLowerCase();
    final presents = _salle.remoteParticipants.values;
    final identites = {for (final p in presents) normal(p.identity)};
    final noms = {for (final p in presents) normal(p.name)}..remove('');
    final attendus = <String>[];
    for (final invite in r.invites) {
      if (invite.reponse == 'declined' || invite.idUtilisateur == _idUtilisateur) continue;
      final ids = [?invite.idUtilisateur, invite.id].map((i) => '$i');
      final connecte = identites.any(
        (identite) => ids.any(
          (id) => identite == id || identite.endsWith('-$id') || identite.endsWith(':$id'),
        ),
      );
      if (connecte || (invite.email != null && identites.contains(normal(invite.email)))) continue;
      final nom =
          (invite.idUtilisateur == null ? null : annuaire.personnes[invite.idUtilisateur]?.nom) ??
          invite.nom ??
          invite.email ??
          'Invité';
      if (!noms.contains(normal(nom))) attendus.add(nom);
    }
    return attendus;
  }

  void _ouvrirParticipants(DroitsSalleVisio Function() droits) => ouvrirParticipantsVisio(
    context,
    ContexteParticipantsVisio(
      salle: _salle,
      coAnimateur: _coAnimateur,
      droits: droits,
      nom: nomParticipant,
      compteDe: compteDe,
      invitesAttendus: _invitesAttendus,
      surCouperMicro: couperMicroDe,
      surRetirer: retirer,
      surAnimation: basculerAnimation,
      surInviter: inviter,
    ),
  );

  @override
  void dispose() {
    _quittee = true;
    _chrono?.cancel();
    arreterServicePartage();
    for (final sujet in [sujetDiscussionVisio, sujetAnimationVisio, sujetReactionVisio]) {
      _salle.unregisterTextStreamHandler(sujet);
    }
    _salle.removeListener(_rafraichir);
    _ecoute?.dispose();
    _salle.disconnect();
    _salle.dispose();
    _messages.dispose();
    _coAnimateur.dispose();
    super.dispose();
  }

  String get _duree {
    final debut = _debut;
    if (debut == null) return '';
    final ecart = DateTime.now().difference(debut);
    String deux(int n) => n.toString().padLeft(2, '0');
    final minutes = '${deux(ecart.inMinutes.remainder(60))}:${deux(ecart.inSeconds.remainder(60))}';
    return ecart.inHours > 0 ? '${ecart.inHours}:$minutes' : minutes;
  }

  // Droits du compte dans cette salle, recalculés à chaque délégation.
  DroitsSalleVisio _droits() {
    final utilisateur = ref.read(utilisateurConnecteProvider).value;
    final r = rendezVous;
    if (utilisateur == null || r == null) return DroitsSalleVisio.aucun;
    return DroitsSalleVisio.de(
      rendezVous: r,
      idUtilisateur: utilisateur.id,
      idCoAnimateur: _coAnimateur.value,
      peutGerer: utilisateur.peut('appointments.manage'),
      aDroitEnregistrer: utilisateur.peut('appointments.record'),
      estDuCabinet: annuaire.personnes[utilisateur.id]?.estInterne ?? false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(detailRendezVousProvider(widget.idRendezVous)).value;
    ref.watch(annuaireRendezVousProvider);
    ref.watch(utilisateurConnecteProvider);
    final titre = r?.titre ?? 'Visio CNX-LINK';
    final fin = _fin;
    final droits = _droits();
    final local = _salle.localParticipant;
    final distants = _salle.remoteParticipants.values.toList();
    final enReunion = fin == null && _erreur == null && !_connexionEnCours;
    final heureFin = _heureFin;
    final reste = heureFin?.difference(DateTime.now());
    final dejaProlonge = (r?.estProlonge ?? false) || _finProlongee != null;

    return PopScope(
      canPop: !enReunion,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) _demanderSortie(droits);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0B141A),
        body: fin != null
            ? EcranFinVisio(fin: fin, titre: titre, surRetour: () => context.pop())
            : SceneVisio(
                enReunion: enReunion,
                connexionEnCours: _connexionEnCours,
                erreur: _erreur,
                local: local,
                distants: distants,
                nomParticipant: nomParticipant,
                titre: titre,
                sousTitre: !enReunion
                    ? 'Visio CNX-LINK'
                    : distants.isEmpty
                    ? 'En attente des participants…'
                    : distants.length == 1
                    ? _duree
                    : '$_duree · ${distants.length + 1} participants',
                avertissement: _avertissement,
                enregistre: enregistre,
                bandeauFin:
                    enReunion && reste != null && reste > Duration.zero && reste <= alerteFinVisio
                    ? BandeauFinVisio(
                        reste: reste,
                        peutProlonger:
                            droits.estOrganisateur && !dejaProlonge && r?.statut == 'confirmed',
                        dejaProlonge: dejaProlonge,
                        peutAnimer: droits.peutAnimer,
                        enProlongation: enProlongation,
                        surProlonger: prolonger,
                      )
                    : null,
                reactions: _reactions,
                selecteurReactions: _reactionsOuvertes
                    ? SelecteurReactions(surReaction: _reagir)
                    : null,
                surRetour: () => _demanderSortie(droits),
                surErreurRetour: () => context.pop(),
                boutonsHaut: [
                  BoutonFlottantVisio(
                    icone: Icons.cameraswitch_outlined,
                    libelle: 'Changer de caméra',
                    surAppui: (local?.isCameraEnabled() ?? false) ? _retournerCamera : null,
                  ),
                  BoutonFlottantVisio(
                    icone: Icons.group_outlined,
                    libelle: 'Participants',
                    surAppui: () => _ouvrirParticipants(_droits),
                  ),
                  BoutonFlottantVisio(
                    icone: Icons.emoji_emotions_outlined,
                    libelle: 'Réagir',
                    actif: _reactionsOuvertes,
                    surAppui: () => setState(() => _reactionsOuvertes = !_reactionsOuvertes),
                  ),
                  BoutonFlottantVisio(
                    icone: _ecranPartage
                        ? Icons.stop_screen_share_outlined
                        : Icons.screen_share_outlined,
                    libelle: _ecranPartage ? 'Arrêter le partage' : 'Partager mon écran',
                    actif: _ecranPartage,
                    surAppui: _basculerEcran,
                  ),
                  if (droits.peutEnregistrer)
                    BoutonFlottantVisio(
                      icone: enregistre ? Icons.stop_rounded : Icons.fiber_manual_record_rounded,
                      libelle: enregistre ? "Arrêter l'enregistrement" : 'Enregistrer la réunion',
                      couleurIcone: const Color(0xFFFF5A5F),
                      surAppui: enregistrementOccupe ? null : basculerEnregistrement,
                    ),
                ],
                barre: BarreCommandesVisio(
                  micro: local?.isMicrophoneEnabled() ?? false,
                  camera: local?.isCameraEnabled() ?? false,
                  hautParleur: _hautParleur,
                  nonLus: _nonLus,
                  surMicro: _basculerMicro,
                  surCamera: _basculerCamera,
                  surHautParleur: _basculerHautParleur,
                  surDiscussion: _ouvrirDiscussion,
                  surQuitter: () => _demanderSortie(droits),
                ),
              ),
      ),
    );
  }
}
