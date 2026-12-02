import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

import '../../noyau/format/format_cnx.dart';
import '../../noyau/theme/couleurs.dart';

// Vignette d'un participant : sa caméra (ou ses initiales), bord vert quand il
// parle. La grande vignette porte le nom en haut à gauche ; les petites, le nom
// en bas avec un point vert et l'état du micro en haut à droite.
class VignetteVisio extends StatelessWidget {
  const VignetteVisio({
    super.key,
    required this.participant,
    required this.estMoi,
    this.grande = false,
  });

  final Participant participant;
  final bool estMoi;
  final bool grande;

  String get _nom =>
      estMoi ? 'Vous' : (participant.name.isNotEmpty ? participant.name : participant.identity);

  @override
  Widget build(BuildContext context) {
    final piste = participant.videoTrackPublications
        .where((p) => p.source == TrackSource.camera && p.track != null && !p.muted)
        .firstOrNull
        ?.track;
    final rayon = BorderRadius.circular(grande ? 28 : 22);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFD9DEE5),
        borderRadius: rayon,
        border: Border.all(
          color: participant.isSpeaking ? CouleursCnx.primaireVif : Colors.transparent,
          width: 2.5,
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
                radius: grande ? 42 : 28,
                backgroundColor: CouleursCnx.primaire,
                child: Text(
                  FormatCnx.initiales(
                    estMoi && participant.name.isNotEmpty ? participant.name : _nom,
                  ),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: grande ? 22 : 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          if (grande)
            Positioned(left: 12, top: 12, child: _PuceNom(nom: _nom, avecInitiales: true))
          else ...[
            Positioned(left: 8, right: 8, bottom: 8, child: _PuceNom(nom: _nom, avecPoint: true)),
            Positioned(top: 8, right: 8, child: _EtatMicro(coupe: participant.isMuted)),
          ],
        ],
      ),
    );
  }
}

// Nom sur une pastille blanche translucide.
class _PuceNom extends StatelessWidget {
  const _PuceNom({required this.nom, this.avecInitiales = false, this.avecPoint = false});

  final String nom;
  final bool avecInitiales;
  final bool avecPoint;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: EdgeInsets.fromLTRB(avecInitiales ? 4 : 10, 4, 12, 4),
        decoration: BoxDecoration(
          color: const Color(0xB3FFFFFF),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (avecInitiales) ...[
              CircleAvatar(
                radius: 13,
                backgroundColor: CouleursCnx.texte,
                child: Text(
                  FormatCnx.initiales(nom),
                  style: const TextStyle(fontSize: 10.5, color: Colors.white),
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (avecPoint) ...[
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: CouleursCnx.primaireVif,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                nom,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: CouleursCnx.texte,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EtatMicro extends StatelessWidget {
  const _EtatMicro({required this.coupe});

  final bool coupe;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: const BoxDecoration(color: Color(0x80FFFFFF), shape: BoxShape.circle),
      child: Icon(
        coupe ? Icons.mic_off_rounded : Icons.mic_none_rounded,
        size: 18,
        color: coupe ? CouleursCnx.erreur : CouleursCnx.texte,
      ),
    );
  }
}
