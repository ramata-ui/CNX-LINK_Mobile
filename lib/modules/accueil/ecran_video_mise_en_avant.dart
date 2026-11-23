import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../noyau/theme/couleurs.dart';
import '../annonces/modeles_annonces.dart';

class EcranVideoMiseEnAvant extends StatefulWidget {
  const EcranVideoMiseEnAvant({super.key, required this.annonce});

  final Annonce annonce;

  @override
  State<EcranVideoMiseEnAvant> createState() => _EcranVideoMiseEnAvantState();
}

class _EcranVideoMiseEnAvantState extends State<EcranVideoMiseEnAvant> {
  VideoPlayerController? _video;
  bool _chargement = true;
  bool _erreur = false;
  bool _sonActif = false;
  bool _finNotifiee = false;

  @override
  void initState() {
    super.initState();
    _demarrer();
  }

  @override
  void dispose() {
    _video
      ?..removeListener(_verifierFin)
      ..dispose();
    super.dispose();
  }

  Future<void> _demarrer() async {
    final video = VideoPlayerController.networkUrl(Uri.parse(widget.annonce.urlMedia!));
    _video = video;
    video.addListener(_verifierFin);
    try {
      await video.initialize();
      await video.setVolume(0);
      await video.play();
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
    if (_finNotifiee || video == null || !video.value.isInitialized || !video.value.isCompleted) {
      return;
    }
    _finNotifiee = true;
    Navigator.of(context).pop(true);
  }

  Future<void> _basculerSon() async {
    final video = _video;
    if (video == null) return;
    final actif = !_sonActif;
    await video.setVolume(actif ? 1 : 0);
    if (mounted) setState(() => _sonActif = actif);
  }

  Future<void> _reessayer() async {
    setState(() {
      _chargement = true;
      _erreur = false;
    });
    await _demarrer();
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: CouleursCnx.fondEcran,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (video?.value.isInitialized == true)
              FittedBox(
                child: SizedBox(
                  width: video!.value.size.width,
                  height: video.value.size.height,
                  child: VideoPlayer(video),
                ),
              )
            else
              const ColoredBox(color: CouleursCnx.fondEcran),
            if (_chargement)
              const Center(child: CircularProgressIndicator(color: CouleursCnx.primaire)),
            if (_erreur)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('La vidéo ne peut pas être lue pour le moment.'),
                    TextButton(onPressed: _reessayer, child: const Text('Réessayer')),
                  ],
                ),
              ),
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 0, 0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xCC111928),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      child: Text(
                        widget.annonce.titre.toLowerCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8, right: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Material(
                        color: const Color(0xAA111928),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: _sonActif ? 'Couper le son' : 'Activer le son',
                          onPressed: _chargement || _erreur ? null : _basculerSon,
                          color: Colors.white,
                          icon: Icon(
                            _sonActif ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          backgroundColor: const Color(0xCC111928),
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0x99FFFFFF)),
                        ),
                        onPressed: () => Navigator.of(context).pop(false),
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.chevron_right_rounded, size: 18),
                        label: const Text('Passer'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (video?.value.isInitialized == true)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                    child: VideoProgressIndicator(
                      video!,
                      allowScrubbing: false,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      colors: const VideoProgressColors(
                        playedColor: Colors.white,
                        bufferedColor: Color(0x99FFFFFF),
                        backgroundColor: Color(0x66FFFFFF),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
