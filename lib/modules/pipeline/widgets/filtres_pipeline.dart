import 'package:flutter/material.dart';

import '../../../composants/defilement.dart';
import '../../../noyau/theme/couleurs.dart';
import '../modeles_pipeline.dart';
import '../regles_pipeline.dart';

// Une tuile par étape (Opportunités, Offres, Projets) avec son nombre ; celle
// choisie est teintée de vert. Elles remplacent les onglets.
class TuilesEtapes extends StatelessWidget {
  const TuilesEtapes({
    super.key,
    required this.etapes,
    required this.actuelle,
    required this.comptes,
    required this.surChoix,
  });

  final List<EtapePipeline> etapes;
  final EtapePipeline actuelle;
  final Map<EtapePipeline, int> comptes;
  final ValueChanged<EtapePipeline> surChoix;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (index, etape) in etapes.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(
            child: _Tuile(
              libelle: etape.pluriel,
              nombre: comptes[etape] ?? 0,
              active: etape == actuelle,
              surAppui: () => surChoix(etape),
            ),
          ),
        ],
      ],
    );
  }
}

class _Tuile extends StatelessWidget {
  const _Tuile({
    required this.libelle,
    required this.nombre,
    required this.active,
    required this.surAppui,
  });

  final String libelle;
  final int nombre;
  final bool active;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? CouleursCnx.primaireClair : CouleursCnx.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: surAppui,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    libelle,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: active ? const Color(0xFF0F5B36) : CouleursCnx.texteSecondaire,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                Text('$nombre', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Pilules « Toutes », « Initialisation », « Réalisation »… : blanches, noire
// quand choisie, le nombre dans une pastille.
class FiltrePhases extends StatelessWidget {
  const FiltrePhases({
    super.key,
    required this.affaires,
    required this.phase,
    required this.surChoix,
  });

  final List<AffairePipeline> affaires;
  final String? phase;
  final ValueChanged<String?> surChoix;

  @override
  Widget build(BuildContext context) {
    Widget pilule(String libelle, int nombre, String? valeur) {
      final actif = phase == valeur;
      return ElementDefilant(
        constructeur: (reveler) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Material(
            color: actif ? const Color(0xFF231F20) : CouleursCnx.surface,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () {
                reveler();
                surChoix(valeur);
              },
              child: Container(
                height: 38,
                padding: const EdgeInsets.fromLTRB(14, 0, 8, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      libelle,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: actif ? FontWeight.w600 : FontWeight.w500,
                        color: actif ? Colors.white : CouleursCnx.texte,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      constraints: const BoxConstraints(minWidth: 22),
                      height: 22,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: actif ? const Color(0xFFFFD27A) : const Color(0xFFEEF0F3),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Text(
                        '$nombre',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: CouleursCnx.texte,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          pilule('Toutes', affaires.length, null),
          for (final filtre in filtresPhase)
            pilule(
              filtre.libelle,
              affaires.where((a) => a.statut == filtre.cle).length,
              filtre.cle,
            ),
        ],
      ),
    );
  }
}
