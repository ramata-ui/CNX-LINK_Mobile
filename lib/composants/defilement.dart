import 'package:flutter/widgets.dart';

// Dans une rangée d'onglets ou de pastilles qui défile, comme sur Facebook :
// l'élément touché glisse au centre, ce qui fait apparaître ceux qui étaient
// cachés à côté. Seule la rangée horizontale bouge, jamais la page autour.
void revelerElement(BuildContext context) {
  final rangee = Scrollable.maybeOf(context, axis: Axis.horizontal);
  final element = context.findRenderObject();
  if (rangee == null || element == null) return;
  rangee.position.ensureVisible(
    element,
    alignment: 0.5,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
  );
}

// Enveloppe un élément de la rangée : `reveler` est à appeler dans son appui.
class ElementDefilant extends StatelessWidget {
  const ElementDefilant({super.key, required this.constructeur});

  final Widget Function(VoidCallback reveler) constructeur;

  @override
  Widget build(BuildContext context) => constructeur(() => revelerElement(context));
}
