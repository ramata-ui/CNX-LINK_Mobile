import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../modeles_mes_demandes.dart';
import '../regles_mes_demandes.dart';
import 'elements_mes_demandes.dart';

// Carte d'un domaine en forme de chemise (onglet en haut à gauche) : vert
// très clair si le compte y est engagé, gris sinon.
class CarteChemiseDomaine extends StatelessWidget {
  const CarteChemiseDomaine({super.key, required this.domaine, required this.surAppui});

  final DomaineCapacite domaine;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    final engage = domaine.estEngage;
    final fond = engage ? CouleursDemandes.vertClair : CouleursDemandes.gris;
    const corps = BorderRadius.only(
      topRight: Radius.circular(16),
      bottomLeft: Radius.circular(16),
      bottomRight: Radius.circular(16),
    );

    return Semantics(
      button: surAppui != null,
      label: '${domaine.nom}, ${engage ? 'engagé' : 'non engagé'}',
      child: GestureDetector(
        onTap: surAppui,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FractionallySizedBox(
              widthFactor: 0.58,
              child: Container(
                height: 14,
                decoration: BoxDecoration(
                  color: fond,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                ),
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 156),
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                decoration: BoxDecoration(color: fond, borderRadius: corps),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconeDomaine(
                      domaine: domaine,
                      couleur: engage ? CouleursCnx.primaire : CouleursDemandes.secondaire,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      engage ? 'Engagé' : 'Non engagé',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: engage ? CouleursCnx.primaire : CouleursDemandes.secondaire,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      domaine.nom,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        color: CouleursCnx.texte,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: 4),
                    Text(
                      resumeDomaine(domaine),
                      style: const TextStyle(fontSize: 12.5, color: CouleursDemandes.secondaire),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Domaines deux par deux ; les cartes d'une même rangée ont la même hauteur.
class GrilleDomaines extends StatelessWidget {
  const GrilleDomaines({super.key, required this.domaines, required this.surAppui});

  final List<DomaineCapacite> domaines;
  final void Function(DomaineCapacite)? surAppui;

  @override
  Widget build(BuildContext context) {
    final rangees = [
      for (var i = 0; i < domaines.length; i += 2) domaines.skip(i).take(2).toList(),
    ];
    return Column(
      children: [
        for (final rangee in rangees)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            // Hauteur de la plus haute carte (nom sur deux lignes, grand texte), 170 au moins.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, domaine) in rangee.indexed) ...[
                    if (index > 0) const SizedBox(width: 10),
                    Expanded(
                      child: CarteChemiseDomaine(
                        domaine: domaine,
                        surAppui: surAppui == null ? null : () => surAppui!(domaine),
                      ),
                    ),
                  ],
                  if (rangee.length == 1) ...[
                    const SizedBox(width: 10),
                    const Expanded(child: SizedBox()),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
