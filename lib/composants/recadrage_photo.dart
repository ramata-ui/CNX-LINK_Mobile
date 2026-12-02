import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

// Recadrage d'une photo avant envoi, comme sur WhatsApp : fond noir, cadre rond,
// la photo se déplace et s'agrandit au doigt, un bouton la fait pivoter d'un quart
// de tour. « Valider » renvoie le carré recadré (512 px), « Annuler » rien.
// Après la caméra, les libellés deviennent « Aperçu », « Reprendre » et « Utiliser cette photo ».
Future<File?> recadrerPhoto(
  BuildContext context,
  File photo, {
  String titre = 'Recadrer la photo',
  String annuler = 'Annuler',
  String valider = 'Valider',
}) => Navigator.of(context).push<File>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => _EcranRecadrage(photo: photo, titre: titre, annuler: annuler, valider: valider),
  ),
);

class _EcranRecadrage extends StatefulWidget {
  const _EcranRecadrage({
    required this.photo,
    required this.titre,
    required this.annuler,
    required this.valider,
  });

  final File photo;
  final String titre;
  final String annuler;
  final String valider;

  @override
  State<_EcranRecadrage> createState() => _EcranRecadrageState();
}

class _EcranRecadrageState extends State<_EcranRecadrage> {
  // Côté du carré enregistré.
  static const _cote = 512;

  final _transformation = TransformationController();
  ui.Image? _image;
  bool _enregistrement = false;
  String? _erreur;

  // Taille de la photo à l'écran et côté du cadre, pour retrouver la zone choisie.
  Size _affichee = Size.zero;
  double _cadre = 0;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _transformation.dispose();
    _image?.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    try {
      final codec = await ui.instantiateImageCodec(await widget.photo.readAsBytes());
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      if (!mounted) return image.dispose();
      setState(() => _image = image);
    } catch (_) {
      if (mounted) setState(() => _erreur = 'Impossible de lire cette image.');
    }
  }

  // Quart de tour à droite : l'image elle-même est redessinée tournée.
  Future<void> _pivoter() async {
    final image = _image;
    if (image == null) return;
    final enregistreur = ui.PictureRecorder();
    Canvas(enregistreur)
      ..translate(image.height.toDouble(), 0)
      ..rotate(math.pi / 2)
      ..drawImage(image, Offset.zero, Paint()..filterQuality = FilterQuality.high);
    final tournee = await enregistreur.endRecording().toImage(image.height, image.width);
    if (!mounted) return tournee.dispose();
    setState(() {
      _image = tournee;
      _cadre = 0; // recentrer au prochain affichage
    });
    image.dispose();
  }

  // Place la photo pour qu'elle couvre tout le cadre, centrée.
  void _placer(double cadre, ui.Image image) {
    final echelle = cadre / math.min(image.width, image.height);
    _affichee = Size(image.width * echelle, image.height * echelle);
    _cadre = cadre;
    // Modifiée sur place, sans prévenir : on est en pleine construction de l'écran.
    _transformation.value.setFrom(
      Matrix4.identity()
        ..translateByDouble(-(_affichee.width - cadre) / 2, -(_affichee.height - cadre) / 2, 0, 1),
    );
  }

  Future<void> _valider() async {
    final image = _image;
    if (image == null || _enregistrement) return;
    setState(() => _enregistrement = true);
    try {
      // Zone visible dans le cadre, en coordonnées de la photo affichée, puis de l'image.
      final matrice = _transformation.value;
      final zoom = matrice.getMaxScaleOnAxis();
      final versImage = image.width / _affichee.width;
      final source = Rect.fromLTWH(
        -matrice.getTranslation().x / zoom * versImage,
        -matrice.getTranslation().y / zoom * versImage,
        _cadre / zoom * versImage,
        _cadre / zoom * versImage,
      );
      final enregistreur = ui.PictureRecorder();
      Canvas(enregistreur).drawImageRect(
        image,
        source,
        Rect.fromLTWH(0, 0, _cote.toDouble(), _cote.toDouble()),
        Paint()..filterQuality = FilterQuality.high,
      );
      final carre = await enregistreur.endRecording().toImage(_cote, _cote);
      final octets = await carre.toByteData(format: ui.ImageByteFormat.png);
      carre.dispose();
      final dossier = await getTemporaryDirectory();
      final fichier = File(
        '${dossier.path}/photo_profil_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await fichier.writeAsBytes(octets!.buffer.asUint8List());
      if (mounted) Navigator.of(context).pop(fichier);
    } catch (_) {
      if (mounted) {
        setState(() {
          _enregistrement = false;
          _erreur = "Impossible d'enregistrer la photo recadrée.";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Annuler',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                  Expanded(
                    child: Text(
                      widget.titre,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Faire pivoter',
                    onPressed: image == null || _enregistrement ? null : _pivoter,
                    icon: const Icon(Icons.rotate_90_degrees_cw_outlined, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: image == null
                  ? Center(
                      child: _erreur == null
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(_erreur!, style: const TextStyle(color: Colors.white70)),
                    )
                  : LayoutBuilder(
                      builder: (context, contraintes) {
                        final cadre = math.min(contraintes.maxWidth, contraintes.maxHeight) - 32;
                        if (cadre != _cadre) _placer(cadre, image);
                        return Center(
                          child: SizedBox.square(
                            dimension: cadre,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                // La photo peut déborder du cadre : on voit ce qui sera coupé, assombri.
                                InteractiveViewer(
                                  transformationController: _transformation,
                                  constrained: false,
                                  clipBehavior: Clip.none,
                                  minScale: 1,
                                  maxScale: 5,
                                  child: SizedBox(
                                    width: _affichee.width,
                                    height: _affichee.height,
                                    child: RawImage(image: image, fit: BoxFit.fill),
                                  ),
                                ),
                                const IgnorePointer(
                                  child: CustomPaint(size: Size.infinite, painter: _MasqueRond()),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (_erreur != null && image != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_erreur!, style: const TextStyle(color: Color(0xFFFCA5A5))),
              ),
            const Text(
              'Déplacez et agrandissez la photo avec vos doigts',
              style: TextStyle(color: Colors.white60, fontSize: 12.5),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: _enregistrement ? null : () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: Text(widget.annuler, style: const TextStyle(fontSize: 15.5)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: image == null || _enregistrement ? null : _valider,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF099955),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      ),
                      child: _enregistrement
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              widget.valider,
                              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Assombrit tout autour du cadre rond et le borde de blanc, comme WhatsApp.
class _MasqueRond extends CustomPainter {
  const _MasqueRond();

  @override
  void paint(Canvas canvas, Size size) {
    final cercle = Rect.fromLTWH(0, 0, size.width, size.height);
    final autour = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(cercle.inflate(2000))
      ..addOval(cercle);
    canvas
      ..drawPath(autour, Paint()..color = const Color(0xB3000000))
      ..drawOval(
        cercle,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white,
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
