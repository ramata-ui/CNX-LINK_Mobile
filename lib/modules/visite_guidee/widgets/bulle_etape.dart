import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../modeles_visite.dart';

// Bulle d'une étape : progression, titre, texte, puis Précédent / Suivant.
// La croix ignore la visite (elle reste dans « Visites guidées »).
class BulleEtape extends StatelessWidget {
  const BulleEtape({
    super.key,
    required this.etape,
    required this.index,
    required this.total,
    required this.surSuivant,
    required this.surPrecedent,
    required this.surIgnorer,
  });

  final EtapeVisite etape;
  final int index;
  final int total;
  final VoidCallback surSuivant;
  final VoidCallback surPrecedent;
  final VoidCallback surIgnorer;

  bool get _derniere => index == total - 1;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CouleursCnx.surface,
      elevation: 8,
      shadowColor: const Color(0x33000000),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 10, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _EnteteBulle(index: index, total: total, surIgnorer: surIgnorer),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    etape.titre,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: CouleursCnx.texte,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    etape.texte,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: CouleursCnx.texteCorps,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Boutons(
              premiere: index == 0,
              derniere: _derniere,
              surPrecedent: surPrecedent,
              surSuivant: surSuivant,
            ),
          ],
        ),
      ),
    );
  }
}

class _EnteteBulle extends StatelessWidget {
  const _EnteteBulle({required this.index, required this.total, required this.surIgnorer});

  final int index;
  final int total;
  final VoidCallback surIgnorer;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          index == total - 1 ? 'Dernière étape' : 'Étape ${index + 1} sur $total',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: CouleursCnx.primaire,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (index + 1) / total,
              minHeight: 4,
              color: CouleursCnx.primaireVif,
              backgroundColor: CouleursCnx.primaireClair,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Ignorer la visite',
          visualDensity: VisualDensity.compact,
          onPressed: surIgnorer,
          icon: const Icon(Icons.close_rounded, size: 20, color: CouleursCnx.texteSecondaire),
        ),
      ],
    );
  }
}

class _Boutons extends StatelessWidget {
  const _Boutons({
    required this.premiere,
    required this.derniere,
    required this.surPrecedent,
    required this.surSuivant,
  });

  final bool premiere;
  final bool derniere;
  final VoidCallback surPrecedent;
  final VoidCallback surSuivant;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (!premiere)
          TextButton.icon(
            onPressed: surPrecedent,
            style: TextButton.styleFrom(foregroundColor: CouleursCnx.texteSecondaire),
            icon: const Icon(Icons.chevron_left_rounded),
            label: const Text('Précédent'),
          ),
        const Spacer(),
        FilledButton(
          onPressed: surSuivant,
          style: FilledButton.styleFrom(
            backgroundColor: CouleursCnx.primaire,
            minimumSize: const Size(112, 42),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(derniere ? 'Terminer' : 'Suivant'),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}
