import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../noyau/theme/couleurs.dart';

// Barre du bas : lecture/pause, progression qu'on peut faire glisser, temps.
class BarreCommandesVideo extends StatelessWidget {
  const BarreCommandesVideo({
    super.key,
    required this.video,
    required this.surLecture,
    this.couleurControles = Colors.white,
    this.peutAvancer = true,
  });

  final VideoPlayerController video;
  final VoidCallback surLecture;
  final Color couleurControles;
  final bool peutAvancer;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: video,
      builder: (_, etat, _) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
        child: Row(
          children: [
            IconButton(
              tooltip: etat.isPlaying ? 'Pause' : 'Lecture',
              onPressed: surLecture,
              color: couleurControles,
              icon: Icon(etat.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
            ),
            Expanded(
              child: VideoProgressIndicator(
                video,
                allowScrubbing: peutAvancer,
                padding: const EdgeInsets.symmetric(vertical: 12),
                colors: const VideoProgressColors(
                  playedColor: CouleursCnx.primaireVif,
                  bufferedColor: Color(0x668D97A5),
                  backgroundColor: Color(0x338D97A5),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${formaterTempsVideo(etat.position)} / ${formaterTempsVideo(etat.duration)}',
              style: TextStyle(color: couleurControles, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }
}

// « 1:07 », « 12:30 ».
String formaterTempsVideo(Duration duree) {
  final secondes = duree.inSeconds;
  return '${secondes ~/ 60}:${(secondes % 60).toString().padLeft(2, '0')}';
}
