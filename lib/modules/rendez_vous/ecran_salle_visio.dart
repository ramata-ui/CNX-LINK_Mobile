import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:livekit_client/livekit_client.dart';

import '../../noyau/api/resultat.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_rendez_vous.dart';

// Salle de visio CNX-LINK d'un rendez-vous. Comme sur le site web, l'API donne un
// jeton (POST /appointments/{id}/livekit-token) et le téléphone se connecte
// directement au serveur LiveKit : l'API ne relaie jamais le son ni l'image.
// Caméra frontale et micro activés à l'entrée ; une caméra ou un micro
// indisponible n'empêche pas d'entrer dans la réunion.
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
    final participants = <Participant>[?local, ..._salle.remoteParticipants.values];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) _quitter();
      },
      child: Scaffold(
        backgroundColor: CouleursCnx.nuit,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    const Icon(Icons.videocam_rounded, color: Colors.white),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Visio CNX-LINK · ${participants.length} participant${participants.length > 1 ? 's' : ''}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              if (_avertissement != null)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0x33F5A524),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _avertissement!,
                    style: const TextStyle(color: Colors.white, fontSize: 12.5),
                  ),
                ),
              Expanded(child: _contenu(participants)),
              if (_erreur == null && !_connexionEnCours) _barreCommandes(local),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contenu(List<Participant> participants) {
    if (_connexionEnCours) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 14),
            Text('Connexion à la réunion…', style: TextStyle(color: Colors.white)),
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
              const Icon(Icons.videocam_off_rounded, color: Colors.white70, size: 48),
              const SizedBox(height: 12),
              Text(
                _erreur!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: () => context.pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                child: const Text('Retour au rendez-vous'),
              ),
            ],
          ),
        ),
      );
    }
    // Une colonne jusqu'à deux personnes, puis une grille de deux colonnes.
    final colonnes = participants.length <= 2 ? 1 : 2;
    final lignes = (participants.length / colonnes).ceil();
    return LayoutBuilder(
      builder: (context, contraintes) => GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: colonnes,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: participants.length <= 4
              ? ((contraintes.maxWidth - 24 - 10 * (colonnes - 1)) / colonnes) /
                    ((contraintes.maxHeight - 24 - 10 * (lignes - 1)) / lignes)
              : 3 / 4,
        ),
        itemCount: participants.length,
        itemBuilder: (_, index) => _Vignette(participant: participants[index], estMoi: index == 0),
      ),
    );
  }

  Widget _barreCommandes(LocalParticipant? local) {
    final micro = local?.isMicrophoneEnabled() ?? false;
    final camera = local?.isCameraEnabled() ?? false;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _BoutonCommande(
            icone: micro ? Icons.mic_rounded : Icons.mic_off_rounded,
            libelle: micro ? 'Couper le micro' : 'Activer le micro',
            actif: micro,
            surAppui: _basculerMicro,
          ),
          _BoutonCommande(
            icone: camera ? Icons.videocam_rounded : Icons.videocam_off_rounded,
            libelle: camera ? 'Couper la caméra' : 'Activer la caméra',
            actif: camera,
            surAppui: _basculerCamera,
          ),
          _BoutonCommande(
            icone: Icons.cameraswitch_rounded,
            libelle: 'Changer de caméra',
            actif: true,
            surAppui: camera ? _retournerCamera : null,
          ),
          _BoutonCommande(
            icone: Icons.call_end_rounded,
            libelle: 'Quitter la réunion',
            actif: true,
            danger: true,
            surAppui: _quitter,
          ),
        ],
      ),
    );
  }
}

class _Vignette extends StatelessWidget {
  const _Vignette({required this.participant, required this.estMoi});

  final Participant participant;
  final bool estMoi;

  @override
  Widget build(BuildContext context) {
    final publication = participant.videoTrackPublications
        .where((p) => p.source == TrackSource.camera && p.track != null && !p.muted)
        .firstOrNull;
    final piste = publication?.track;
    final nom = estMoi
        ? 'Vous'
        : (participant.name.isNotEmpty ? participant.name : participant.identity);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1F2A3C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: participant.isSpeaking ? CouleursCnx.primaireVif : Colors.transparent,
          width: 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (piste is VideoTrack)
            VideoTrackRenderer(
              piste,
              fit: VideoViewFit.cover,
              mirrorMode: estMoi ? VideoViewMirrorMode.mirror : VideoViewMirrorMode.off,
            )
          else
            Center(
              child: CircleAvatar(
                radius: 34,
                backgroundColor: CouleursCnx.primaire,
                child: Text(
                  FormatCnx.initiales(estMoi ? participant.name : nom),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          Positioned(
            left: 8,
            bottom: 8,
            right: 8,
            child: Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (participant.isMuted) ...[
                          const Icon(Icons.mic_off_rounded, size: 14, color: Colors.white),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            nom,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BoutonCommande extends StatelessWidget {
  const _BoutonCommande({
    required this.icone,
    required this.libelle,
    required this.actif,
    required this.surAppui,
    this.danger = false,
  });

  final IconData icone;
  final String libelle;
  final bool actif;
  final VoidCallback? surAppui;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: libelle,
      child: Material(
        color: danger
            ? const Color(0xFFDC2626)
            : actif
            ? const Color(0x33FFFFFF)
            : Colors.white,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: surAppui,
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(icone, color: danger || actif ? Colors.white : CouleursCnx.texte, size: 26),
          ),
        ),
      ),
    );
  }
}
