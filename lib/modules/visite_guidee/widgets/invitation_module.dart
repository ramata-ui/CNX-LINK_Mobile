import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../modeles_visite.dart';

// Invitation discrète au premier passage sur un écran : elle ne bloque rien.
// « Plus tard » ou la croix la retirent pour de bon ; le guide reste dans
// « Visites guidées ».
class InvitationModule extends StatelessWidget {
  const InvitationModule({
    super.key,
    required this.visite,
    required this.nombreEtapes,
    required this.surReponse,
  });

  final VisiteGuidee visite;
  final int nombreEtapes;
  final ValueChanged<bool> surReponse;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CouleursCnx.surface,
      elevation: 6,
      shadowColor: const Color(0x33000000),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.explore_outlined, color: CouleursCnx.primaire),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Texte(visite: visite, nombreEtapes: nombreEtapes, surReponse: surReponse),
            ),
            IconButton(
              tooltip: 'Fermer l’invitation',
              visualDensity: VisualDensity.compact,
              onPressed: () => surReponse(false),
              icon: const Icon(Icons.close_rounded, size: 20, color: CouleursCnx.texteSecondaire),
            ),
          ],
        ),
      ),
    );
  }
}

class _Texte extends StatelessWidget {
  const _Texte({required this.visite, required this.nombreEtapes, required this.surReponse});

  final VisiteGuidee visite;
  final int nombreEtapes;
  final ValueChanged<bool> surReponse;

  @override
  Widget build(BuildContext context) {
    final etapes = '$nombreEtapes étape${nombreEtapes > 1 ? 's' : ''}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Première visite sur ${visite.titre} ?',
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          '${visite.resume} $etapes.',
          style: const TextStyle(fontSize: 13, height: 1.4, color: CouleursCnx.texteSecondaire),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            FilledButton(
              onPressed: () => surReponse(true),
              style: FilledButton.styleFrom(
                backgroundColor: CouleursCnx.primaire,
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Découvrir'),
            ),
            const SizedBox(width: 6),
            TextButton(
              onPressed: () => surReponse(false),
              style: TextButton.styleFrom(foregroundColor: CouleursCnx.texteSecondaire),
              child: const Text('Plus tard'),
            ),
          ],
        ),
      ],
    );
  }
}
