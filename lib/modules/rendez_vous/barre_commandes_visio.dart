import 'package:flutter/material.dart';

import '../../noyau/theme/couleurs.dart';

// Pilule flottante des commandes : micro, caméra et changement de caméra en
// ronds blancs, puis le rond rouge pour quitter.
class BarreCommandesVisio extends StatelessWidget {
  const BarreCommandesVisio({
    super.key,
    required this.micro,
    required this.camera,
    required this.surMicro,
    required this.surCamera,
    required this.surRetourner,
    required this.surQuitter,
  });

  final bool micro;
  final bool camera;
  final VoidCallback surMicro;
  final VoidCallback surCamera;
  final VoidCallback? surRetourner;
  final VoidCallback surQuitter;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0x99B8C0CC),
        borderRadius: BorderRadius.circular(40),
        boxShadow: const [
          BoxShadow(color: Color(0x1F111928), blurRadius: 20, offset: Offset(0, 8)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          _Rond(
            icone: micro ? Icons.mic_none_rounded : Icons.mic_off_rounded,
            libelle: micro ? 'Couper le micro' : 'Activer le micro',
            coupe: !micro,
            surAppui: surMicro,
          ),
          _Rond(
            icone: camera ? Icons.videocam_outlined : Icons.videocam_off_outlined,
            libelle: camera ? 'Couper la caméra' : 'Activer la caméra',
            coupe: !camera,
            surAppui: surCamera,
          ),
          _Rond(
            icone: Icons.cameraswitch_outlined,
            libelle: 'Changer de caméra',
            fonce: true,
            surAppui: surRetourner,
          ),
          _Rond(
            icone: Icons.call_end_rounded,
            libelle: 'Quitter la réunion',
            danger: true,
            surAppui: surQuitter,
          ),
        ],
      ),
    );
  }
}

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
  final VoidCallback? surAppui;
  final bool coupe;
  final bool fonce;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fond = danger
        ? const Color(0xFFF0533F)
        : fonce
        ? CouleursCnx.texte
        : Colors.white;
    final couleur = danger || fonce
        ? Colors.white
        : coupe
        ? CouleursCnx.erreur
        : CouleursCnx.texte;
    return Tooltip(
      message: libelle,
      child: Material(
        color: surAppui == null ? fond.withValues(alpha: 0.5) : fond,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: surAppui,
          child: SizedBox(width: 52, height: 52, child: Icon(icone, color: couleur, size: 24)),
        ),
      ),
    );
  }
}
