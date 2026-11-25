import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'widgets/barre_commandes_video.dart';
import 'widgets/erreur_video.dart';

// Lecteur vidéo plein écran, sur fond noir : la vidéo démarre seule, un appui
// la met en pause ou la relance, la barre du bas permet de se déplacer.
class EcranLecteurVideo extends StatefulWidget {
  const EcranLecteurVideo({super.key, required this.adresse, this.titre});

  final Uri adresse;
  final String? titre;

  @override
  State<EcranLecteurVideo> createState() => _EcranLecteurVideoState();
}

class _EcranLecteurVideoState extends State<EcranLecteurVideo> {
  late final VideoPlayerController _video = VideoPlayerController.networkUrl(widget.adresse);
  bool _erreur = false;

  @override
  void initState() {
    super.initState();
    _demarrer();
  }

  Future<void> _demarrer() async {
    try {
      await _video.initialize();
      await _video.play();
      if (mounted) setState(() {});
    } on Exception {
      if (mounted) setState(() => _erreur = true);
    }
  }

  @override
  void dispose() {
    _video.dispose();
    super.dispose();
  }

  void _basculerLecture() {
    _video.value.isPlaying ? _video.pause() : _video.play();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(widget.titre ?? 'Vidéo', maxLines: 1, overflow: TextOverflow.ellipsis),
          leading: IconButton(
            tooltip: 'Fermer',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: SafeArea(child: _contenu()),
      ),
    );
  }

  Widget _contenu() {
    if (_erreur) return ErreurVideo(adresse: widget.adresse);
    if (!_video.value.isInitialized) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    return Column(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: _basculerLecture,
            child: Center(
              child: AspectRatio(aspectRatio: _video.value.aspectRatio, child: VideoPlayer(_video)),
            ),
          ),
        ),
        BarreCommandesVideo(video: _video, surLecture: _basculerLecture),
      ],
    );
  }
}
