import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:livekit_client/livekit_client.dart';

import '../../noyau/api/resultat.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/theme/couleurs.dart';
import 'barre_commandes_visio.dart';
import 'depot_rendez_vous.dart';
import 'vignette_visio.dart';

// Salle de visio CNX-LINK d'un rendez-vous. Comme sur le site web, l'API donne un
// jeton (POST /appointments/{id}/livekit-token) et le téléphone se connecte
// directement au serveur LiveKit : l'API ne relaie jamais le son ni l'image.
// Caméra frontale et micro activés à l'entrée ; une caméra ou un micro
// indisponible n'empêche pas d'entrer dans la réunion. Affichage clair : titre du
// rendez-vous et participants en haut, grande vignette de la personne qui parle,
// les autres en dessous, commandes dans une pilule flottante.
class EcranSalleVisio extends ConsumerStatefulWidget {
  const EcranSalleVisio({super.key, required this.idRendezVous});

  final int idRendezVous;

  @override
  ConsumerState<EcranSalleVisio> createState() => _EcranSalleVisioState();
}

class _EcranSalleVisioState extends ConsumerState<EcranSalleVisio> {
  final _salle = Room(roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true));
  EventsListener<RoomEvent>? _ecoute;
  bool _connexionEnCours = true;
  bool _quittee = false;
  String? _erreur;
  String? _avertissement;
  CameraPosition _camera = CameraPosition.front;

  @override
  void initState() {
    super.initState();
    _salle.addListener(_rafraichir);
    _ecoute = _salle.createListener()
      ..on<RoomDisconnectedEvent>((_) {
        if (mounted && !_quittee) {
          setState(() => _erreur = 'La réunion est terminée ou la connexion a été perdue.');
        }
      });
    _entrer();
  }

  void _rafraichir() {
    if (mounted) setState(() {});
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
    setState(() => _connexionEnCours = false);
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

  Future<void> _quitter() async {
    _quittee = true;
    await _salle.disconnect();
    if (mounted) context.pop();
  }

  Future<void> _basculerMicro() async {
    final local = _salle.localParticipant;
    if (local == null) return;
    try {
      await local.setMicrophoneEnabled(!local.isMicrophoneEnabled());
    } catch (_) {
      setState(() => _avertissement = "Impossible d'activer votre micro.");
    }
  }

  Future<void> _basculerCamera() async {
    final local = _salle.localParticipant;
    if (local == null) return;
    try {
      await local.setCameraEnabled(!local.isCameraEnabled());
    } catch (_) {
      setState(() => _avertissement = "Impossible d'activer votre caméra.");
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

  @override
  void dispose() {
    _quittee = true;
    _salle.removeListener(_rafraichir);
    _ecoute?.dispose();
    _salle.disconnect();
    _salle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final local = _salle.localParticipant;
    final distants = _salle.remoteParticipants.values.toList();
    final participants = <Participant>[?local, ...distants];
    final titre =
        ref.watch(detailRendezVousProvider(widget.idRendezVous)).value?.titre ?? 'Visio CNX-LINK';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) _quitter();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFE9EDF1),
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  _EnTete(titre: titre, participants: participants, surRetour: _quitter),
                  if (_avertissement != null) _Avertissement(texte: _avertissement!),
                  Expanded(child: _contenu(local, distants)),
                ],
              ),
              if (_erreur == null && !_connexionEnCours)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 16,
                  child: Center(
                    child: BarreCommandesVisio(
                      micro: local?.isMicrophoneEnabled() ?? false,
                      camera: local?.isCameraEnabled() ?? false,
                      surMicro: _basculerMicro,
                      surCamera: _basculerCamera,
                      surRetourner: (local?.isCameraEnabled() ?? false) ? _retournerCamera : null,
                      surQuitter: _quitter,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contenu(LocalParticipant? local, List<RemoteParticipant> distants) {
    if (_connexionEnCours) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: CouleursCnx.primaire),
            SizedBox(height: 14),
            Text('Connexion à la réunion…', style: TextStyle(color: CouleursCnx.texte)),
          ],
        ),
      );
    }
    if (_erreur != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.videocam_off_rounded, color: CouleursCnx.texteSecondaire, size: 48),
              const SizedBox(height: 12),
              Text(
                _erreur!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: CouleursCnx.texte, fontSize: 15),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.pop(),
                style: FilledButton.styleFrom(backgroundColor: CouleursCnx.primaire),
                child: const Text('Retour au rendez-vous'),
              ),
            ],
          ),
        ),
      );
    }
    // En grand : la personne qui parle, sinon le premier participant distant,
    // sinon soi-même. Les autres en dessous, deux par ligne.
    final vedette = distants.where((p) => p.isSpeaking).firstOrNull ?? distants.firstOrNull;
    final Participant? grand = vedette ?? local;
    final autres = <Participant>[
      if (vedette != null) ?local,
      ...distants.where((p) => p != vedette),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
      child: Column(
        children: [
          Expanded(
            flex: 3,
            child: grand == null
                ? const SizedBox.shrink()
                : VignetteVisio(participant: grand, estMoi: grand == local, grande: true),
          ),
          if (autres.isNotEmpty) ...[
            const SizedBox(height: 10),
            Expanded(
              flex: 2,
              child: LayoutBuilder(
                builder: (context, contraintes) => GridView.builder(
                  padding: EdgeInsets.zero,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: autres.length <= 2
                        ? ((contraintes.maxWidth - 10) / 2) / contraintes.maxHeight
                        : 3 / 4,
                  ),
                  itemCount: autres.length,
                  itemBuilder: (_, i) =>
                      VignetteVisio(participant: autres[i], estMoi: autres[i] == local),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Bouton retour rond blanc, titre du rendez-vous et participants en pastilles.
class _EnTete extends StatelessWidget {
  const _EnTete({required this.titre, required this.participants, required this.surRetour});

  final String titre;
  final List<Participant> participants;
  final VoidCallback surRetour;

  @override
  Widget build(BuildContext context) {
    final nombre = participants.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Material(
            color: Colors.white,
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Quitter la réunion',
              onPressed: surRetour,
              icon: const Icon(Icons.arrow_back_rounded, color: CouleursCnx.texte),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                Text(
                  'Visio CNX-LINK · $nombre participant${nombre > 1 ? 's' : ''}',
                  style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
                ),
              ],
            ),
          ),
          _Pastilles(participants: participants),
        ],
      ),
    );
  }
}

// Initiales des trois premiers participants, qui se chevauchent, puis le nombre restant.
class _Pastilles extends StatelessWidget {
  const _Pastilles({required this.participants});

  final List<Participant> participants;

  @override
  Widget build(BuildContext context) {
    final montres = participants.take(3).toList();
    final reste = participants.length - montres.length;
    final pastilles = [
      for (final p in montres) FormatCnx.initiales(p.name.isNotEmpty ? p.name : p.identity),
      if (reste > 0) '+$reste',
    ];
    return SizedBox(
      width: 22.0 * pastilles.length + 14,
      height: 36,
      child: Stack(
        children: [
          for (var i = 0; i < pastilles.length; i++)
            Positioned(
              left: 22.0 * i,
              child: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == montres.length ? CouleursCnx.texte : CouleursCnx.primaireClair,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFE9EDF1), width: 2),
                ),
                child: Text(
                  pastilles[i],
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: i == montres.length ? Colors.white : CouleursCnx.primaire,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Avertissement extends StatelessWidget {
  const _Avertissement({required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(texte, style: const TextStyle(color: CouleursCnx.texte, fontSize: 12.5)),
    );
  }
}
