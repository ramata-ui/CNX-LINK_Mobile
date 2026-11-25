import 'package:flutter/material.dart';

// Reflet lumineux qui balaie les blocs du squelette de gauche à droite.
// Immobile quand le téléphone demande de réduire les animations.
class Scintillement extends StatefulWidget {
  const Scintillement({super.key, required this.child});

  final Widget child;

  @override
  State<Scintillement> createState() => _ScintillementState();
}

class _ScintillementState extends State<Scintillement> with SingleTickerProviderStateMixin {
  static const _fond = Color(0xFFE9ECEF);
  static const _reflet = Color(0xFFF7F8FA);

  late final AnimationController _balayage = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduit = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduit) {
      _balayage.stop();
    } else if (!_balayage.isAnimating) {
      _balayage.repeat();
    }
  }

  @override
  void dispose() {
    _balayage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _balayage,
      child: widget.child,
      builder: (_, enfant) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (zone) => _degrade(_balayage.value).createShader(zone),
        child: enfant,
      ),
    );
  }

  // Bande claire qui va de -1 (avant l'écran) à +2 (après) en largeur relative.
  LinearGradient _degrade(double avancee) {
    final centre = -1 + 3 * avancee;
    return LinearGradient(
      begin: Alignment(centre - 1, -0.3),
      end: Alignment(centre + 1, 0.3),
      colors: const [_fond, _reflet, _fond],
      stops: const [0.35, 0.5, 0.65],
    );
  }
}
