import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

// Caméra plein écran pour la photo de profil : caméra frontale d'abord, cercle
// guide pour placer le visage, déclencheur au centre, bouton pour retourner la
// caméra. Renvoie la photo prise, ou rien si l'on ferme.
Future<File?> prendrePhotoProfil(BuildContext context) => Navigator.of(
  context,
).push<File>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const EcranCameraProfil()));

class EcranCameraProfil extends StatefulWidget {
  const EcranCameraProfil({super.key});

  @override
  State<EcranCameraProfil> createState() => _EcranCameraProfilState();
}

class _EcranCameraProfilState extends State<EcranCameraProfil> with WidgetsBindingObserver {
  List<CameraDescription> _cameras = const [];
  CameraController? _controleur;
  int _indexCamera = 0;
  bool _prise = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _demarrer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controleur?.dispose();
    super.dispose();
  }

  // La caméra est rendue quand l'appli passe en arrière-plan, reprise au retour.
  @override
  void didChangeAppLifecycleState(AppLifecycleState etat) {
    final controleur = _controleur;
    if (controleur == null || !controleur.value.isInitialized) return;
    if (etat == AppLifecycleState.inactive) {
      controleur.dispose();
      setState(() => _controleur = null);
    } else if (etat == AppLifecycleState.resumed) {
      _ouvrir(_indexCamera);
    }
  }

  Future<void> _demarrer() async {
    try {
      _cameras = await availableCameras();
    } on CameraException {
      _cameras = const [];
    }
    if (!mounted) return;
    if (_cameras.isEmpty) {
      setState(() => _erreur = 'Aucune caméra disponible sur cet appareil.');
      return;
    }
    final frontale = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.front);
    await _ouvrir(frontale < 0 ? 0 : frontale);
  }

  Future<void> _ouvrir(int index) async {
    final ancien = _controleur;
    final controleur = CameraController(_cameras[index], ResolutionPreset.high, enableAudio: false);
    setState(() {
      _controleur = null;
      _indexCamera = index;
    });
    await ancien?.dispose();
    try {
      await controleur.initialize();
    } on CameraException catch (e) {
      await controleur.dispose();
      if (!mounted) return;
      setState(
        () => _erreur = e.code == 'CameraAccessDenied'
            ? "L'accès à la caméra est refusé. Autorisez-le dans les réglages du téléphone."
            : "Impossible d'ouvrir la caméra.",
      );
      return;
    }
    if (!mounted) return controleur.dispose();
    setState(() {
      _controleur = controleur;
      _erreur = null;
    });
  }

  void _retourner() {
    if (_cameras.length < 2 || _prise) return;
    _ouvrir((_indexCamera + 1) % _cameras.length);
  }

  Future<void> _prendre() async {
    final controleur = _controleur;
    if (controleur == null || !controleur.value.isInitialized || _prise) return;
    setState(() => _prise = true);
    try {
      final photo = await controleur.takePicture();
      if (mounted) Navigator.of(context).pop(File(photo.path));
    } on CameraException {
      if (mounted) {
        setState(() {
          _prise = false;
          _erreur = "La photo n'a pas pu être prise. Réessayez.";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controleur = _controleur;
    final prete = controleur != null && controleur.value.isInitialized;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (prete) _Apercu(controleur: controleur),
          if (!prete && _erreur == null)
            const Center(child: CircularProgressIndicator(color: Colors.white)),
          const IgnorePointer(child: CustomPaint(painter: _CercleGuide())),
          SafeArea(
            child: Column(
              children: [
                _BarreHaut(surFermer: () => Navigator.of(context).pop()),
                const Spacer(),
                Text(
                  _erreur ?? 'Placez votre visage dans le cercle',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _erreur == null ? Colors.white : const Color(0xFFFCA5A5),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 28),
                _Commandes(
                  surPrendre: prete && !_prise ? _prendre : null,
                  surRetourner: _cameras.length > 1 && !_prise ? _retourner : null,
                  enCours: _prise,
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Aperçu qui remplit l'écran sans être déformé (le surplus est coupé).
class _Apercu extends StatelessWidget {
  const _Apercu({required this.controleur});

  final CameraController controleur;

  @override
  Widget build(BuildContext context) {
    final taille = controleur.value.previewSize;
    if (taille == null) return CameraPreview(controleur);
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        // La caméra donne sa taille en paysage : on l'inverse pour le portrait.
        child: SizedBox(
          width: taille.height,
          height: taille.width,
          child: CameraPreview(controleur),
        ),
      ),
    );
  }
}

class _BarreHaut extends StatelessWidget {
  const _BarreHaut({required this.surFermer});

  final VoidCallback surFermer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        children: [
          _BoutonVerre(icone: Icons.close_rounded, libelle: 'Fermer', surAppui: surFermer),
          const Expanded(
            child: Text(
              'Photo de profil',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }
}

class _Commandes extends StatelessWidget {
  const _Commandes({required this.surPrendre, required this.surRetourner, required this.enCours});

  final VoidCallback? surPrendre;
  final VoidCallback? surRetourner;
  final bool enCours;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        const SizedBox(width: 48),
        Semantics(
          button: true,
          label: 'Prendre la photo',
          child: GestureDetector(
            onTap: surPrendre,
            child: Container(
              width: 78,
              height: 78,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: surPrendre == null && !enCours ? Colors.white38 : Colors.white,
                ),
                child: enCours
                    ? const Padding(
                        padding: EdgeInsets.all(18),
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : null,
              ),
            ),
          ),
        ),
        _BoutonVerre(
          icone: Icons.cameraswitch_rounded,
          libelle: 'Retourner la caméra',
          taille: 48,
          surAppui: surRetourner,
        ),
      ],
    );
  }
}

// Bouton rond translucide sur la vue de la caméra.
class _BoutonVerre extends StatelessWidget {
  const _BoutonVerre({
    required this.icone,
    required this.libelle,
    required this.surAppui,
    this.taille = 44,
  });

  final IconData icone;
  final String libelle;
  final VoidCallback? surAppui;
  final double taille;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: libelle,
      child: Material(
        color: Colors.white.withValues(alpha: surAppui == null ? 0.08 : 0.18),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: surAppui,
          child: SizedBox.square(
            dimension: taille,
            child: Icon(icone, color: surAppui == null ? Colors.white38 : Colors.white),
          ),
        ),
      ),
    );
  }
}

// Assombrit l'écran autour d'un cercle en pointillés où placer le visage.
class _CercleGuide extends CustomPainter {
  const _CercleGuide();

  @override
  void paint(Canvas canvas, Size size) {
    final rayon = size.width * 0.36;
    final centre = Offset(size.width / 2, size.height * 0.42);
    final cercle = Rect.fromCircle(center: centre, radius: rayon);
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addOval(cercle),
      Paint()..color = const Color(0x8C000000),
    );
    final trait = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: 0.85);
    const morceaux = 48;
    const pas = 2 * 3.141592653589793 / morceaux;
    for (var i = 0; i < morceaux; i++) {
      canvas.drawArc(cercle, i * pas, pas * 0.55, false, trait);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
