import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/theme/couleurs.dart';
import '../depot_pipeline.dart';
import '../modeles_pipeline.dart';
import '../regles_pipeline.dart';
import 'bloc_fiche.dart';

// Onglet « Cycle d'affaire » : frise verticale des six étapes, comme le site web
// sur mobile. Étapes passées en vert, étape actuelle mise en avant, date de début de chacune.
class OngletCycle extends ConsumerWidget {
  const OngletCycle({super.key, required this.affaire});

  final AffairePipeline affaire;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dates = datesDuCycle(affaire);
    final actuelle = indexEtapeActuelle(affaire.statut);

    return ListeOnglet(
      surRechargement: () => ref.refresh(affaireProvider(affaire.id).future),
      enfants: [
        BlocFiche(
          intitule: "Cycle d'affaire",
          enfant: Column(
            children: [
              for (var i = 0; i < etapesCycle.length; i++)
                _EtapeFrise(
                  libelle: etapesCycle[i].libelle,
                  detail: etapesCycle[i].detail,
                  date: dates[etapesCycle[i].cle],
                  etat: i < actuelle
                      ? _Etat.passee
                      : (i == actuelle ? _Etat.actuelle : _Etat.aVenir),
                  estDerniere: i == etapesCycle.length - 1,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _Etat { passee, actuelle, aVenir }

class _EtapeFrise extends StatelessWidget {
  const _EtapeFrise({
    required this.libelle,
    required this.detail,
    required this.date,
    required this.etat,
    required this.estDerniere,
  });

  final String libelle;
  final String detail;
  final DateTime? date;
  final _Etat etat;
  final bool estDerniere;

  @override
  Widget build(BuildContext context) {
    final couleur = switch (etat) {
      _Etat.passee => CouleursCnx.primaireVif,
      _Etat.actuelle => CouleursCnx.primaire,
      _Etat.aVenir => CouleursCnx.bordure,
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: etat == _Etat.aVenir ? CouleursCnx.surface : couleur,
                    shape: BoxShape.circle,
                    border: Border.all(color: couleur, width: 2),
                  ),
                  child: etat == _Etat.passee
                      ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                      : null,
                ),
                if (!estDerniere)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: etat == _Etat.passee ? CouleursCnx.primaireVif : CouleursCnx.bordure,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: estDerniere ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          libelle,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: etat == _Etat.actuelle ? FontWeight.w800 : FontWeight.w600,
                            color: etat == _Etat.aVenir
                                ? CouleursCnx.texteSecondaire
                                : CouleursCnx.texte,
                          ),
                        ),
                      ),
                      if (date != null)
                        Text(
                          FormatCnx.date(date),
                          style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                  ),
                  if (etat == _Etat.actuelle)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Étape actuelle',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: CouleursCnx.primaire,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
