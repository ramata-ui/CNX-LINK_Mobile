import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';
import '../../pipeline/regles_pipeline.dart';
import 'elements_mes_demandes.dart';

// Opportunités, offres et projets du compte sur le domaine : trois cases qui
// ouvrent le pipeline sur leur étape ; les projets en vert.
class RepartitionDomaine extends StatelessWidget {
  const RepartitionDomaine({super.key, required this.repartition});

  // null pendant le chargement du pipeline.
  final Map<EtapePipeline, int>? repartition;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (index, etape) in EtapePipeline.values.indexed) ...[
          if (index > 0) const SizedBox(width: 6),
          Expanded(
            child: _Case(
              libelle: switch (etape) {
                EtapePipeline.opportunite => 'Opportunités',
                EtapePipeline.offre => 'Offres',
                EtapePipeline.projet => 'Projets',
              },
              valeur: repartition == null ? '…' : '${repartition![etape] ?? 0}',
              vert: etape == EtapePipeline.projet,
              surAppui: () => context.go(Routes.versPipeline(etape: etape.name)),
            ),
          ),
        ],
      ],
    );
  }
}

class _Case extends StatelessWidget {
  const _Case({
    required this.libelle,
    required this.valeur,
    required this.vert,
    required this.surAppui,
  });

  final String libelle;
  final String valeur;
  final bool vert;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: vert ? CouleursDemandes.vertClair : CouleursDemandes.gris,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: surAppui,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  libelle,
                  style: TextStyle(
                    fontSize: 12,
                    color: vert ? CouleursCnx.primaire : CouleursDemandes.secondaire,
                  ),
                ),
              ),
              Text(valeur, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}
