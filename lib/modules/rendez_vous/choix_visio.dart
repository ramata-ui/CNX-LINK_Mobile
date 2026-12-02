import 'package:flutter/material.dart';

import '../../noyau/theme/couleurs.dart';
import 'pastille_choix.dart';

// Outil de visio d'une demande en ligne, comme sur le site web : visio CNX-LINK
// ou Google Meet. Google Meet reste verrouillé tant que le Google Calendar du
// compte n'est pas connecté ; un encadré l'explique et propose de le connecter
// si le compte en a le droit.
class ChoixVisio extends StatelessWidget {
  const ChoixVisio({
    super.key,
    required this.outil,
    required this.agendaConnecte,
    required this.peutConnecter,
    required this.connexionEnCours,
    required this.meetIndisponible,
    required this.surChoix,
    required this.surConnecter,
  });

  // « livekit » ou « google_meet ».
  final String outil;
  final bool agendaConnecte;
  final bool peutConnecter;
  final bool connexionEnCours;

  // Organisateur sans Google Agenda : le lien Meet ne pourrait pas être créé.
  final bool meetIndisponible;
  final ValueChanged<String> surChoix;
  final VoidCallback surConnecter;

  @override
  Widget build(BuildContext context) {
    final meet = agendaConnecte && outil == 'google_meet';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            PastilleChoix(
              libelle: 'Visio CNX-LINK',
              choisie: !meet,
              surAppui: () => surChoix('livekit'),
            ),
            Opacity(
              opacity: agendaConnecte ? 1 : 0.45,
              child: PastilleChoix(
                libelle: 'Google Meet',
                choisie: meet,
                surAppui: agendaConnecte ? () => surChoix('google_meet') : () {},
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (!meet)
          const Text(
            'Visioconférence CNX-LINK, à rejoindre depuis l’application.',
            style: TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
          ),
        if (meetIndisponible)
          const Text(
            "Google Meet n'est pas disponible pour ce créneau : choisissez la visioconférence CNX-LINK.",
            style: TextStyle(fontSize: 12, color: CouleursCnx.erreur),
          ),
        if (!agendaConnecte) ...[
          const SizedBox(height: 4),
          _EncadreConnexion(
            peutConnecter: peutConnecter,
            connexionEnCours: connexionEnCours,
            surConnecter: surConnecter,
          ),
        ],
      ],
    );
  }
}

class _EncadreConnexion extends StatelessWidget {
  const _EncadreConnexion({
    required this.peutConnecter,
    required this.connexionEnCours,
    required this.surConnecter,
  });

  final bool peutConnecter;
  final bool connexionEnCours;
  final VoidCallback surConnecter;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F5FD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC7CDF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.event_repeat_rounded, size: 17, color: CouleursCnx.information),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  peutConnecter
                      ? 'Pour choisir Google Meet, connectez d’abord votre Google Calendar.'
                      : 'Google Meet n’est pas disponible : votre Google Calendar n’est pas connecté.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: CouleursCnx.texteCorps,
                  ),
                ),
              ),
            ],
          ),
          if (peutConnecter) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: connexionEnCours ? null : surConnecter,
              style: OutlinedButton.styleFrom(
                foregroundColor: CouleursCnx.information,
                side: const BorderSide(color: Color(0xFFC7CDF0)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              icon: connexionEnCours
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.open_in_new_rounded, size: 16),
              label: const Text('Connecter Google Calendar'),
            ),
          ],
        ],
      ),
    );
  }
}
