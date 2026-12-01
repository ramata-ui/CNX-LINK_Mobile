import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Linky, la mascotte de CNX LINK, reprise du site web
// (fonctionnalites/assistant/utilitaires/avatars-linky.ts) : les mêmes animations, converties en GIF (Flutter ne les jouait pas en WebP).

enum ExpressionLinky {
  // Buste qui lève le pouce : tous les toasts de succès.
  content('buste-content.gif'),
  // Tête « oups » : toasts d'erreur.
  oups('tete-oups.gif'),
  // Buste qui réfléchit : recherche sans résultat.
  reflechit('buste-reflechit.gif'),
  // Linky en pied qui saute de joie : profil complété à 100 %.
  celebre('celebre.gif'),
  // Tête fixe, à côté de ses réponses dans le chat.
  tete('tete.gif'),
  // Tête qui cligne des yeux : bouton du chat dans l'en-tête.
  clignement('tete-clignement.gif'),
  // Buste qui tape sur sa tablette pendant qu'il prépare sa réponse.
  ecrit('buste-ecrit.gif'),
  // Buste qui fait coucou, à l'ouverture d'une conversation vide.
  coucou('buste-coucou.gif');

  const ExpressionLinky(this.fichier);

  final String fichier;
}

// Comme le site web : pendant un événement qui a son jeu d'images, Linky porte
// son accessoire (ruban bleu en novembre, bonnet de Noël tout le mois de décembre).
// La date est celle du Gabon (UTC+1, sans heure d'été).
String? evenementLinkyDuJour([DateTime? maintenant]) {
  final auGabon = (maintenant ?? DateTime.now()).toUtc().add(const Duration(hours: 1));
  return switch (auGabon.month) {
    11 => 'novembre-bleu',
    12 => 'noel',
    _ => null,
  };
}

String cheminLinky(ExpressionLinky expression, {DateTime? maintenant}) {
  final evenement = evenementLinkyDuJour(maintenant);
  return 'assets/images/linky/${evenement == null ? '' : '$evenement/'}${expression.fichier}';
}

// Linky animé. Les images sont lues et enchaînées ici, image par image, avec leur
// propre minuterie : Image.asset laisse l'animation figée sur certains téléphones
// (économie d'énergie qui coupe les animations, constaté sur un TECNO).
class ImageLinky extends StatefulWidget {
  const ImageLinky(ExpressionLinky this.expression, {super.key, this.taille = 40, this.description})
    : fichier = null;

  // Image animée donnée par son chemin (GIF ou WebP animé), lue de la même façon.
  const ImageLinky.fichier(String this.fichier, {super.key, this.taille = 40, this.description})
    : expression = null;

  final ExpressionLinky? expression;
  final String? fichier;
  final double taille;
  final String? description;

  String get chemin => fichier ?? cheminLinky(expression!);

  @override
  State<ImageLinky> createState() => _ImageLinkyState();
}

class _ImageLinkyState extends State<ImageLinky> {
  ui.Codec? _codec;
  ui.Image? _image;
  Timer? _minuterie;
  int _serie = 0;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void didUpdateWidget(ImageLinky ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.chemin != widget.chemin) _charger();
  }

  Future<void> _charger() async {
    final serie = ++_serie;
    _arreter();
    try {
      final donnees = await rootBundle.load(widget.chemin);
      final codec = await ui.instantiateImageCodec(donnees.buffer.asUint8List());
      if (!mounted || serie != _serie) {
        codec.dispose();
        return;
      }
      _codec = codec;
      await _suivante(serie);
    } catch (_) {
      // Image introuvable ou illisible : rien à afficher, l'écran reste utilisable.
    }
  }

  Future<void> _suivante(int serie) async {
    final codec = _codec;
    if (codec == null) return;
    final trame = await codec.getNextFrame();
    if (!mounted || serie != _serie) {
      trame.image.dispose();
      return;
    }
    final ancienne = _image;
    setState(() => _image = trame.image);
    ancienne?.dispose();
    if (codec.frameCount > 1) {
      final duree = trame.duration == Duration.zero
          ? const Duration(milliseconds: 100)
          : trame.duration;
      _minuterie = Timer(duree, () => _suivante(serie));
    }
  }

  void _arreter() {
    _minuterie?.cancel();
    _minuterie = null;
    _codec?.dispose();
    _codec = null;
  }

  @override
  void dispose() {
    _serie++;
    _arreter();
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Les GIF sont petits (96 à 320 px) : agrandissement lissé pour limiter le flou.
    final image = RawImage(
      image: _image,
      width: widget.taille,
      height: widget.taille,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
    return widget.description == null
        ? ExcludeSemantics(child: image)
        : Semantics(label: widget.description, image: true, child: image);
  }
}
