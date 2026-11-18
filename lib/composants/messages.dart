import 'dart:async';

import 'package:flutter/material.dart';

import '../noyau/theme/couleurs.dart';
import 'linky.dart';

// Toast en haut de l'écran, comme le site web : fond blanc, et Linky à la place
// de l'icône (il lève le pouce sur un succès, fait « oups » sur une erreur).
// Un seul toast à la fois : le nouveau remplace l'ancien.
OverlayEntry? _toastActuel;

void afficherMessage(BuildContext context, String texte, {bool erreur = false}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _toastActuel?.remove();
  late final OverlayEntry entree;
  entree = OverlayEntry(
    builder: (_) => _Toast(
      texte: texte,
      erreur: erreur,
      // Même durée que le site web : 4 s, 5,5 s pour une erreur.
      duree: Duration(milliseconds: erreur ? 5500 : 4000),
      surFin: () {
        if (_toastActuel == entree) _toastActuel = null;
        if (entree.mounted) entree.remove();
      },
    ),
  );
  _toastActuel = entree;
  overlay.insert(entree);
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.texte,
    required this.erreur,
    required this.duree,
    required this.surFin,
  });

  final String texte;
  final bool erreur;
  final Duration duree;
  final VoidCallback surFin;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..forward();
  Timer? _minuterie;

  @override
  void initState() {
    super.initState();
    _minuterie = Timer(widget.duree, _fermer);
  }

  Future<void> _fermer() async {
    _minuterie?.cancel();
    if (!mounted) return;
    await _animation.reverse();
    widget.surFin();
  }

  @override
  void dispose() {
    _minuterie?.cancel();
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final courbe = CurvedAnimation(parent: _animation, curve: Curves.easeOut);
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 10,
      left: 16,
      right: 16,
      child: SafeArea(
        top: false,
        child: FadeTransition(
          opacity: courbe,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, -0.4), end: Offset.zero).animate(courbe),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Material(
                  color: Colors.transparent,
                  child: GestureDetector(
                    onTap: _fermer,
                    // Glisser vers le haut pour le fermer plus tôt.
                    onVerticalDragEnd: (d) {
                      if ((d.primaryVelocity ?? 0) < 0) _fermer();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: widget.erreur ? const Color(0xFFFFFAF7) : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE8EAED)),
                        boxShadow: const [
                          BoxShadow(color: Color(0x14111928), blurRadius: 24, offset: Offset(0, 8)),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ImageLinky(
                            widget.erreur ? ExpressionLinky.oups : ExpressionLinky.content,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              widget.texte,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.45,
                                color: Color(0xFF111928),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Bandeau d'erreur dans un formulaire, au-dessus du bouton d'envoi.
class BandeauErreur extends StatelessWidget {
  const BandeauErreur(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3F2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFECDCA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, size: 18, color: CouleursCnx.erreur),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: const TextStyle(fontSize: 13, color: CouleursCnx.erreur)),
          ),
        ],
      ),
    );
  }
}
