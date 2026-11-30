import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../modeles_visite.dart';
import '../regles_visite.dart';

// Fenêtre « Visites guidées », ouverte depuis le menu ☰ : la visite de
// l'espace en tête, puis le guide de chaque écran avec son état.
class FeuilleVisitesGuidees extends StatelessWidget {
  const FeuilleVisitesGuidees({
    super.key,
    required this.visites,
    required this.progression,
    required this.surLancer,
    required this.surFermer,
  });

  final List<VisiteGuidee> visites;
  final ProgressionVisites progression;
  final ValueChanged<String> surLancer;
  final VoidCallback surFermer;

  @override
  Widget build(BuildContext context) {
    final terminees = nombreTerminees(visites, progression);
    final suivies = visites.length > 1 ? 'visites suivies' : 'visite suivie';

    return GestureDetector(
      onTap: surFermer,
      child: ColoredBox(
        color: const Color(0x99111928),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: GestureDetector(
            onTap: () {},
            child: Material(
              color: CouleursCnx.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              child: SafeArea(
                top: false,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                    children: [
                      _Entete(surFermer: surFermer),
                      const Text(
                        'Une bulle vous montre chaque élément, directement sur l’écran concerné. '
                        'Vous pouvez quitter une visite à tout moment.',
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.5,
                          color: CouleursCnx.texteCorps,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$terminees sur ${visites.length} $suivies',
                        style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
                      ),
                      const SizedBox(height: 8),
                      for (final visite in visites)
                        _LigneVisite(
                          visite: visite,
                          etat: etatGuide(progression[visite.id], visite),
                          surLancer: () => surLancer(visite.id),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Entete extends StatelessWidget {
  const _Entete({required this.surFermer});

  final VoidCallback surFermer;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Visites guidées',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: CouleursCnx.texte),
          ),
        ),
        IconButton(tooltip: 'Fermer', onPressed: surFermer, icon: const Icon(Icons.close_rounded)),
      ],
    );
  }
}

class _LigneVisite extends StatelessWidget {
  const _LigneVisite({required this.visite, required this.etat, required this.surLancer});

  final VisiteGuidee visite;
  final EtatGuide etat;
  final VoidCallback surLancer;

  @override
  Widget build(BuildContext context) {
    final accueil = visite.nature == NatureVisite.accueil;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: accueil ? CouleursCnx.primaireClair : CouleursCnx.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accueil ? const Color(0xFFCBE8D9) : CouleursCnx.bordure),
      ),
      child: Row(
        children: [
          if (etat == EtatGuide.vu) ...[
            const Icon(Icons.check_circle_rounded, size: 18, color: CouleursCnx.primaireVif),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  visite.titre,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  visite.resume,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: surLancer,
            style: TextButton.styleFrom(foregroundColor: CouleursCnx.primaire),
            child: Text(_libelle(accueil), style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  String _libelle(bool accueil) {
    if (!accueil) return actionGuide[etat]!;
    return switch (etat) {
      EtatGuide.enCours => 'Reprendre la visite',
      EtatGuide.vu => 'Revoir la visite',
      _ => 'Démarrer la visite',
    };
  }
}
