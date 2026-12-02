import 'package:flutter/material.dart';

import '../../noyau/theme/couleurs.dart';
import 'regles_visio.dart';

// Bandeau orange deux minutes avant la fin : compte à rebours, et pour
// l'organisateur « Prolonger de 15 / 30 min » (une seule fois).
class BandeauFinVisio extends StatelessWidget {
  const BandeauFinVisio({
    super.key,
    required this.reste,
    required this.peutProlonger,
    required this.dejaProlonge,
    required this.peutAnimer,
    required this.enProlongation,
    required this.surProlonger,
  });

  final Duration reste;
  final bool peutProlonger;
  final bool dejaProlonge;
  final bool peutAnimer;
  final bool enProlongation;
  final ValueChanged<int> surProlonger;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xE6B4531F),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'La réunion se termine dans ${compteAReboursVisio(reste)}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          if (peutProlonger)
            Row(
              spacing: 8,
              children: [
                for (final minutes in const [15, 30])
                  OutlinedButton(
                    onPressed: enProlongation ? null : () => surProlonger(minutes),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white70),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text('Prolonger de $minutes min'),
                  ),
              ],
            )
          else
            Text(
              dejaProlonge
                  ? "La réunion a déjà été prolongée une fois : la salle se fermera à l'heure de fin."
                  : peutAnimer
                  ? 'Tous les participants sortiront de la salle à l’heure de fin.'
                  : "Sans prolongation par l'organisateur, la salle se fermera à l'heure de fin.",
              style: const TextStyle(color: Colors.white, fontSize: 12.5),
            ),
        ],
      ),
    );
  }
}

// Écran de sortie : la raison, le titre du rendez-vous et le retour.
class EcranFinVisio extends StatelessWidget {
  const EcranFinVisio({super.key, required this.fin, required this.titre, required this.surRetour});

  final FinVisio fin;
  final String titre;
  final VoidCallback surRetour;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(color: Color(0x33B53434), shape: BoxShape.circle),
              child: const Icon(Icons.call_end_rounded, color: Color(0xFFF4A3A3), size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              fin.titre,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(titre, style: const TextStyle(color: Colors.white60, fontSize: 14)),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: surRetour,
              style: FilledButton.styleFrom(backgroundColor: CouleursCnx.primaire),
              child: const Text('Retour au rendez-vous'),
            ),
          ],
        ),
      ),
    );
  }
}
