import 'package:flutter/material.dart';

// Pilule grise translucide en bas de la visio, comme les appels vidéo des
// messageries : messagerie (discussion, avec les messages non lus), caméra,
// haut-parleur et micro en ronds blancs, puis le rond rouge pour raccrocher.
class BarreCommandesVisio extends StatelessWidget {
  const BarreCommandesVisio({
    super.key,
    required this.micro,
    required this.camera,
    required this.hautParleur,
    required this.nonLus,
    required this.surMicro,
    required this.surCamera,
    required this.surHautParleur,
    required this.surDiscussion,
    required this.surQuitter,
  });

  final bool micro;
  final bool camera;
  final bool hautParleur;
  final int nonLus;
  final VoidCallback surMicro;
  final VoidCallback surCamera;
  final VoidCallback surHautParleur;
  final VoidCallback surDiscussion;
  final VoidCallback surQuitter;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xB3B9BEC4),
        borderRadius: BorderRadius.circular(36),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Badge(
            isLabelVisible: nonLus > 0,
            label: Text('$nonLus'),
            child: _Rond(
              icone: Icons.chat_rounded,
              libelle: 'Discussion',
              fonce: true,
              surAppui: surDiscussion,
            ),
          ),
          _Rond(
            icone: camera ? Icons.videocam_rounded : Icons.videocam_off_rounded,
            libelle: camera ? 'Couper la caméra' : 'Activer la caméra',
            coupe: !camera,
            surAppui: surCamera,
          ),
          _Rond(
            icone: hautParleur ? Icons.volume_up_rounded : Icons.hearing_rounded,
            libelle: hautParleur ? 'Passer à l’écouteur' : 'Passer au haut-parleur',
            surAppui: surHautParleur,
          ),
          _Rond(
            icone: micro ? Icons.mic_rounded : Icons.mic_off_rounded,
            libelle: micro ? 'Couper le micro' : 'Activer le micro',
            coupe: !micro,
            surAppui: surMicro,
          ),
          _Rond(
            icone: Icons.call_end_rounded,
            libelle: 'Raccrocher',
            danger: true,
            surAppui: surQuitter,
          ),
        ],
      ),
    );
  }
}

// Rond blanc à icône noire ; icône rouge quand l'appareil est coupé ; rond
// gris foncé pour « … » ; rond rouge pour raccrocher.
class _Rond extends StatelessWidget {
  const _Rond({
    required this.icone,
    required this.libelle,
    required this.surAppui,
    this.coupe = false,
    this.fonce = false,
    this.danger = false,
  });

  final IconData icone;
  final String libelle;
  final VoidCallback surAppui;
  final bool coupe;
  final bool fonce;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fond = danger
        ? const Color(0xFFEA0038)
        : fonce
        ? const Color(0xFF5B6168)
        : Colors.white;
    final couleur = danger || fonce
        ? Colors.white
        : coupe
        ? const Color(0xFFEA0038)
        : Colors.black;
    return Tooltip(
      message: libelle,
      child: Material(
        color: fond,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: surAppui,
          child: SizedBox(width: 54, height: 54, child: Icon(icone, size: 26, color: couleur)),
        ),
      ),
    );
  }
}

// Rond gris translucide posé sur la vidéo (retour, caméra, participants…) ;
// vert quand l'option est active (réactions ouvertes, écran partagé).
class BoutonFlottantVisio extends StatelessWidget {
  const BoutonFlottantVisio({
    super.key,
    required this.icone,
    required this.libelle,
    required this.surAppui,
    this.actif = false,
    this.couleurIcone,
  });

  final IconData icone;
  final String libelle;
  final VoidCallback? surAppui;
  final bool actif;
  final Color? couleurIcone;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: libelle,
      child: Material(
        color: actif ? const Color(0xFF099955) : const Color(0x80303539),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: surAppui,
          child: SizedBox(
            width: 50,
            height: 50,
            child: Icon(
              icone,
              size: 24,
              color: surAppui == null ? Colors.white38 : (couleurIcone ?? Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
