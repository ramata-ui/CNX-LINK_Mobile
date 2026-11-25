import 'package:flutter/material.dart';

import 'formes_squelette.dart';
import 'scintillement.dart';

export 'formes_squelette.dart';
export 'os_squelette.dart';
export 'scintillement.dart';

// Forme du contenu attendu, pour un squelette qui lui ressemble.
enum FormeSquelette { liste, cartes, fiche, conversation, tableauDeBord, texte }

// Squelette de chargement : la silhouette du contenu, avec un reflet qui la
// parcourt. Il ne défile pas et se coupe au bas de la zone : on peut le placer
// dans un Expanded comme dans une liste.
class Squelette extends StatelessWidget {
  const Squelette({super.key, this.forme = FormeSquelette.liste});

  final FormeSquelette forme;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement en cours',
      child: ClipRect(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Scintillement(child: _contenu()),
        ),
      ),
    );
  }

  Widget _contenu() {
    return switch (forme) {
      FormeSquelette.liste => const _Repetition(nombre: 8, element: LigneListeSquelette()),
      FormeSquelette.cartes => const _Repetition(nombre: 3, element: CarteSquelette()),
      FormeSquelette.fiche => const FicheSquelette(),
      FormeSquelette.conversation => const ConversationSquelette(),
      FormeSquelette.tableauDeBord => const TableauDeBordSquelette(),
      FormeSquelette.texte => const TexteSquelette(),
    };
  }
}

class _Repetition extends StatelessWidget {
  const _Repetition({required this.nombre, required this.element});

  final int nombre;
  final Widget element;

  @override
  Widget build(BuildContext context) {
    return Column(children: [const SizedBox(height: 8), for (var i = 0; i < nombre; i++) element]);
  }
}
