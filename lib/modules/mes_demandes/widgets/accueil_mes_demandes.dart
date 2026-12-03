import 'package:flutter/material.dart';

import '../../../noyau/format/format_cnx.dart';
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

// Ligne « Mardi · 3 offres en cours → » : la flèche ouvre les requêtes soumises.
class LigneOffresEnCours extends StatelessWidget {
  const LigneOffresEnCours({super.key, required this.nombre, required this.surAppui});

  final int nombre;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    final jour = FormatCnx.jourSansAnnee(DateTime.now()).split(' ').first;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: CouleursDemandes.gris,
            border: Border.all(color: CouleursDemandes.bordure),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            jour,
            style: const TextStyle(fontSize: 15, color: CouleursDemandes.secondaire),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(switch (nombre) {
                0 => 'Aucune offre en cours',
                1 => '1 offre en cours',
                _ => '$nombre offres en cours',
              }, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const Text(
                'Suivies dans vos requêtes',
                style: TextStyle(fontSize: 12.5, color: CouleursDemandes.secondaire),
              ),
            ],
          ),
        ),
        Tooltip(
          message: 'Voir mes requêtes',
          child: Material(
            color: CouleursDemandes.vertClair,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: surAppui,
              child: const SizedBox.square(
                dimension: 44,
                child: Icon(Icons.arrow_forward_rounded, color: CouleursCnx.primaire),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Bouton vert « + Nouvelle requête » en haut à droite.
class BoutonNouvelleRequete extends StatelessWidget {
  const BoutonNouvelleRequete({super.key, required this.surAppui});

  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: surAppui,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text('Nouvelle requête'),
      style: FilledButton.styleFrom(
        backgroundColor: CouleursCnx.primaire,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );
  }
}
