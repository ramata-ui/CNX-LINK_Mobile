import 'package:flutter/material.dart';

import '../../composants/pastille_statut.dart';
import 'regles_support.dart';

// Badges de statut et de priorité, aux couleurs du site web.
class PastilleStatutRequete extends StatelessWidget {
  const PastilleStatutRequete({super.key, required this.statut});

  final String statut;

  @override
  Widget build(BuildContext context) {
    final (fond, texte) = couleursStatut(statut);
    return PastilleStatut(libelle: libelleStatut(statut), fond: fond, texte: texte);
  }
}

class PastillePriorite extends StatelessWidget {
  const PastillePriorite({super.key, required this.libelle});

  final String libelle;

  @override
  Widget build(BuildContext context) {
    final (fond, texte) = couleursPriorite(libelle);
    return PastilleStatut(libelle: libelle, fond: fond, texte: texte);
  }
}
