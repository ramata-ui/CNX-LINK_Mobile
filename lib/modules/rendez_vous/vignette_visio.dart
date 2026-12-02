import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

import '../../noyau/format/format_cnx.dart';
import '../../noyau/theme/couleurs.dart';

// Écran partagé par un participant : en entier (sans rognage), avec son nom.
class VignetteEcranVisio extends StatelessWidget {
  const VignetteEcranVisio({super.key, required this.piste, required this.libelle});

  final VideoTrack piste;
  final String libelle;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          VideoTrackRenderer(piste),
          Positioned(
            left: 12,
            bottom: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: Text(libelle, style: const TextStyle(color: Colors.white, fontSize: 13)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Vidéo d'un participant, ou ses initiales sur fond sombre quand sa caméra est
// coupée. [rayon] 0 pour le plein écran ; [avecNom] ajoute son nom et l'état de
// son micro en bas (mosaïque à plusieurs).
class VignetteVisio extends StatelessWidget {
  const VignetteVisio({
    super.key,
    required this.participant,
    required this.estMoi,
    this.rayon = 0,
    this.avecNom = false,
  });

  final Participant participant;
  final bool estMoi;
  final double rayon;
  final bool avecNom;

  String get _nom =>
      estMoi ? 'Vous' : (participant.name.isNotEmpty ? participant.name : participant.identity);

  @override
  Widget build(BuildContext context) {
    final piste = participant.videoTrackPublications
        .where((p) => p.source == TrackSource.camera && p.track != null && !p.muted)
        .firstOrNull
        ?.track;
    final initiales = FormatCnx.initiales(
      participant.name.isNotEmpty ? participant.name : participant.identity,
    );

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1F2328),
        borderRadius: BorderRadius.circular(rayon),
        border: avecNom && participant.isSpeaking
            ? Border.all(color: CouleursCnx.primaireVif, width: 2.5)
            : null,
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
              child: LayoutBuilder(
                builder: (context, contraintes) {
                  final taille = (contraintes.biggest.shortestSide * 0.32).clamp(36.0, 110.0);
                  return CircleAvatar(
                    radius: taille / 2,
                    backgroundColor: CouleursCnx.primaire,
                    child: Text(
                      initiales,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: taille * 0.34,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );
                },
              ),
            ),
          if (avecNom)
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Row(
                children: [
                  if (participant.isMuted)
                    const Padding(
                      padding: EdgeInsets.only(right: 4),
                      child: Icon(Icons.mic_off_rounded, size: 16, color: Colors.white),
                    ),
                  Flexible(
                    child: Text(
                      _nom,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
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
