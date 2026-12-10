import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import 'elements_mes_demandes.dart';

// Grand titre de l'accueil : « Bonjour Prénom » en gris, puis deux lignes noires.
class TitreAccueilDemandes extends StatelessWidget {
  const TitreAccueilDemandes({
    super.key,
    required this.prenom,
    required this.ligne1,
    required this.ligne2,
  });

  final String prenom;
  final String ligne1;
  final String ligne2;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: prenom.isEmpty ? 'Bonjour\n' : 'Bonjour $prenom\n',
            style: const TextStyle(fontWeight: FontWeight.w400, color: CouleursDemandes.secondaire),
          ),
          TextSpan(text: '$ligne1\n$ligne2'),
        ],
      ),
      style: const TextStyle(
        fontSize: 34,
        height: 1.15,
        fontWeight: FontWeight.w600,
        color: CouleursCnx.texte,
      ),
    );
  }
}

// Bouton vert rond « + » en haut à droite : nouvelle requête.
class BoutonNouvelleRequete extends StatelessWidget {
  const BoutonNouvelleRequete({super.key, required this.surAppui});

  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      onPressed: surAppui,
      tooltip: 'Nouvelle requête',
      icon: const Icon(Icons.add_rounded, size: 24),
      style: IconButton.styleFrom(
        backgroundColor: CouleursCnx.primaire,
        foregroundColor: Colors.white,
        fixedSize: const Size.square(44),
      ),
    );
  }
}
