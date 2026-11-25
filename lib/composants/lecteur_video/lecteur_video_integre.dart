import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../noyau/theme/couleurs.dart';
import 'widgets/barre_commandes_video.dart';

class LecteurVideoIntegre extends StatefulWidget {
  const LecteurVideoIntegre({
    super.key,
    required this.adresse,
    this.peutAvancer = true,
    this.lectureAutomatique = true,
    this.surFin,
  });

  final Uri adresse;
  final bool peutAvancer;
  final bool lectureAutomatique;
  final VoidCallback? surFin;

  @override
  State<LecteurVideoIntegre> createState() => _LecteurVideoIntegreState();
}

class _LecteurVideoIntegreState extends State<LecteurVideoIntegre> {
  VideoPlayerController? _video;
  bool _chargement = true;
  bool _erreur = false;
  bool _finNotifiee = false;

  @override
  void initState() {
    super.initState();
    _initialiser();
  }

  @override
  void dispose() {
    _video
      ?..removeListener(_verifierFin)
      ..dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant LecteurVideoIntegre oldWidget) {
    super.didUpdateWidget(oldWidget);
    final video = _video;
    if (video == null || !video.value.isInitialized) return;
    if (oldWidget.lectureAutomatique != widget.lectureAutomatique) {
      widget.lectureAutomatique ? video.play() : video.pause();
    }
  }

  Future<void> _initialiser() async {
    final video = VideoPlayerController.networkUrl(widget.adresse);
    _video = video;
    video.addListener(_verifierFin);
    try {
      await video.initialize();
      if (widget.lectureAutomatique) await video.play();
      if (!mounted) return;
      setState(() => _chargement = false);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _video = null;
        _chargement = false;
        _erreur = true;
      });
      video.removeListener(_verifierFin);
      await video.dispose();
    }
  }

  void _verifierFin() {
    final video = _video;
    if (_finNotifiee || video == null || !video.value.isInitialized) return;
    if (!video.value.isCompleted) return;
    _finNotifiee = true;
    widget.surFin?.call();
  }

  Future<void> _reessayer() async {
    setState(() {
      _chargement = true;
      _erreur = false;
    });
    await _initialiser();
  }

  void _basculerLecture() {
    final video = _video;
    if (video == null) return;
    video.value.isPlaying ? video.pause() : video.play();
  }

  @override
  Widget build(BuildContext context) {
    if (_erreur) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: const Color(0xFFF2F4F5),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.videocam_off_outlined, color: Color(0xFF687385)),
                const SizedBox(height: 8),
                const Text('La vidéo ne peut pas être lue pour le moment.'),
                TextButton(onPressed: _reessayer, child: const Text('Réessayer')),
              ],
            ),
          ),
        ),
      );
    }

    final video = _video;
    if (_chargement || video == null || !video.value.isInitialized) {
      return const AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: Color(0xFFF2F4F5),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final ratio = video.value.aspectRatio > 0 ? video.value.aspectRatio : 16 / 9;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ColoredBox(
          color: CouleursCnx.fondBoutonRond,
          child: AspectRatio(
            aspectRatio: ratio,
            child: GestureDetector(
              onTap: _basculerLecture,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  FittedBox(
                    child: SizedBox(
                      width: video.value.size.width,
                      height: video.value.size.height,
                      child: VideoPlayer(video),
                    ),
                  ),
                  ValueListenableBuilder<VideoPlayerValue>(
                    valueListenable: video,
                    builder: (context, valeur, _) => valeur.isPlaying
                        ? const SizedBox.shrink()
                        : const DecoratedBox(
                            decoration: BoxDecoration(
                              color: Color(0x99000000),
                              shape: BoxShape.circle,
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(10),
                              child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 32),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ColoredBox(
          color: CouleursCnx.surface,
          child: BarreCommandesVideo(
            video: video,
            surLecture: _basculerLecture,
            couleurControles: CouleursCnx.texteCorps,
            peutAvancer: widget.peutAvancer,
          ),
        ),
      ],
    );
  }
}
