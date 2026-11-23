import 'package:flutter/material.dart';

// Élément qu'une visite peut mettre en lumière, désigné par son nom (comme
// l'attribut data-visite du site). Plusieurs widgets peuvent porter le même
// nom (un en-tête par onglet) : c'est le premier visible à l'écran qui compte.
class CibleVisite extends StatefulWidget {
  const CibleVisite({super.key, required this.nom, required this.child});

  final String nom;
  final Widget child;

  @override
  State<CibleVisite> createState() => _CibleVisiteState();
}

class _CibleVisiteState extends State<CibleVisite> {
  @override
  void initState() {
    super.initState();
    RegistreCibles._ajouter(widget.nom, this);
  }

  @override
  void didUpdateWidget(CibleVisite ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.nom != widget.nom) {
      RegistreCibles._retirer(ancien.nom, this);
      RegistreCibles._ajouter(widget.nom, this);
    }
  }

  @override
  void dispose() {
    RegistreCibles._retirer(widget.nom, this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

abstract final class RegistreCibles {
  static final _cibles = <String, Set<_CibleVisiteState>>{};

  static void _ajouter(String nom, _CibleVisiteState cible) =>
      _cibles.putIfAbsent(nom, () => {}).add(cible);

  static void _retirer(String nom, _CibleVisiteState cible) => _cibles[nom]?.remove(cible);

  // Contexte de la première cible de ce nom visible dans l'écran.
  static BuildContext? contexte(String nom, Size ecran) {
    for (final cible in _cibles[nom] ?? const <_CibleVisiteState>{}) {
      if (!cible.mounted) continue;
      final cadre = _cadreDe(cible.context);
      if (cadre != null && _estVisible(cadre, ecran)) return cible.context;
    }
    return null;
  }

  // Position de la cible à l'écran, ou null si elle n'y est pas.
  static Rect? cadre(String nom, Size ecran) {
    final trouve = contexte(nom, ecran);
    return trouve == null ? null : _cadreDe(trouve);
  }

  static Rect? _cadreDe(BuildContext contexte) {
    final rendu = contexte.findRenderObject();
    if (rendu is! RenderBox || !rendu.attached || !rendu.hasSize) return null;
    return rendu.localToGlobal(Offset.zero) & rendu.size;
  }

  // Un onglet gardé en mémoire hors de l'écran ne compte pas.
  static bool _estVisible(Rect cadre, Size ecran) =>
      cadre.width > 0 && cadre.height > 0 && (Offset.zero & ecran).overlaps(cadre);
}
