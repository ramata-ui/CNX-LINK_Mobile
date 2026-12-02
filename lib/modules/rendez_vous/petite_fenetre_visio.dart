import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

import 'vignette_visio.dart';

// Sa propre caméra en petite fenêtre par-dessus la vidéo de l'autre. On la
// fait glisser du doigt ; lâchée, elle se range dans le coin le plus proche.
class PetiteFenetreVisio extends StatefulWidget {
  const PetiteFenetreVisio({
    super.key,
    required this.participant,
    required this.margeHaut,
    required this.margeBas,
  });

  final Participant participant;
  final double margeHaut;
  final double margeBas;

  @override
  State<PetiteFenetreVisio> createState() => _PetiteFenetreVisioState();
}

class _PetiteFenetreVisioState extends State<PetiteFenetreVisio> {
  static const _largeur = 118.0;
  static const _hauteur = 176.0;
  static const _bord = 14.0;

  // Coin choisi (en bas à droite au départ, au-dessus de la barre) et position
  // pendant le glissé.
  Alignment _coin = Alignment.bottomRight;
  Offset? _glisse;

  Offset _positionDuCoin(Size zone) => Offset(
    _coin.x < 0 ? _bord : zone.width - _largeur - _bord,
    _coin.y < 0 ? widget.margeHaut : zone.height - _hauteur - widget.margeBas,
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final zone = contraintes.biggest;
        final position = _glisse ?? _positionDuCoin(zone);
        return Stack(
          children: [
            AnimatedPositioned(
              duration: Duration(milliseconds: _glisse == null ? 220 : 0),
              curve: Curves.easeOut,
              left: position.dx,
              top: position.dy,
              child: GestureDetector(
                onPanUpdate: (d) => setState(() => _glisse = (_glisse ?? position) + d.delta),
                onPanEnd: (_) => setState(() {
                  final centre = (_glisse ?? position) + const Offset(_largeur / 2, _hauteur / 2);
                  _coin = Alignment(
                    centre.dx < zone.width / 2 ? -1 : 1,
                    centre.dy < zone.height / 2 ? -1 : 1,
                  );
                  _glisse = null;
                }),
                child: Container(
                  width: _largeur,
                  height: _hauteur,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 12)],
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      VignetteVisio(participant: widget.participant, estMoi: true, rayon: 14),
                      // Micro coupé : icône barrée en haut à gauche.
                      if (!widget.participant.isMicrophoneEnabled())
                        const Positioned(
                          left: 8,
                          top: 8,
                          child: Icon(
                            Icons.mic_off_rounded,
                            size: 20,
                            color: Colors.white,
                            shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
