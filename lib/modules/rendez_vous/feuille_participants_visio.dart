import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

import '../../noyau/theme/couleurs.dart';
import 'regles_visio.dart';

// Ce dont la liste des participants a besoin, fourni par la salle.
class ContexteParticipantsVisio {
  const ContexteParticipantsVisio({
    required this.salle,
    required this.coAnimateur,
    required this.droits,
    required this.nom,
    required this.compteDe,
    required this.invitesAttendus,
    required this.surCouperMicro,
    required this.surRetirer,
    required this.surAnimation,
    required this.surInviter,
  });

  final Room salle;
  final ValueNotifier<int?> coAnimateur;
  final DroitsSalleVisio Function() droits;
  final String Function(Participant participant) nom;
  final int? Function(RemoteParticipant participant) compteDe;
  final List<String> Function() invitesAttendus;
  final ValueChanged<RemoteParticipant> surCouperMicro;
  final ValueChanged<RemoteParticipant> surRetirer;
  final ValueChanged<RemoteParticipant> surAnimation;
  final VoidCallback surInviter;
}

// Participants de la réunion, comme le panneau du site : moi, les présents
// (micro coupé, co-animateur) et les invités attendus. Pour qui anime : couper
// un micro, retirer de la salle ; pour l'organisateur : donner ou retirer les
// droits d'animation. « Ajouter » invite quelqu'un pendant la réunion.
Future<void> ouvrirParticipantsVisio(BuildContext context, ContexteParticipantsVisio contexte) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: CouleursCnx.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.7,
        child: ListenableBuilder(
          listenable: Listenable.merge([contexte.salle, contexte.coAnimateur]),
          builder: (context, _) => _ListeParticipants(contexte: contexte),
        ),
      ),
    );

class _ListeParticipants extends StatelessWidget {
  const _ListeParticipants({required this.contexte});

  final ContexteParticipantsVisio contexte;

  @override
  Widget build(BuildContext context) {
    final salle = contexte.salle;
    final droits = contexte.droits();
    final local = salle.localParticipant;
    final distants = salle.remoteParticipants.values.toList();
    final attendus = contexte.invitesAttendus();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
          child: Row(
            children: [
              Text(
                'Participants (${distants.length + 1})',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              if (droits.peutInviter)
                TextButton.icon(
                  onPressed: contexte.surInviter,
                  style: TextButton.styleFrom(foregroundColor: CouleursCnx.primaire),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
                  label: const Text('Ajouter'),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            children: [
              if (local != null)
                _Ligne(
                  nom: 'Vous',
                  parle: local.isSpeaking,
                  microCoupe: !local.isMicrophoneEnabled(),
                ),
              for (final p in distants) _ligneDistante(p, droits),
              for (final nom in attendus)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.radio_button_unchecked, size: 14),
                  title: Text(
                    '$nom — attendu',
                    style: const TextStyle(color: CouleursCnx.texteSecondaire),
                  ),
                ),
              if (distants.isEmpty && attendus.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'En attente des autres participants…',
                    style: TextStyle(color: CouleursCnx.texteSecondaire),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ligneDistante(RemoteParticipant p, DroitsSalleVisio droits) {
    final idCompte = contexte.compteDe(p);
    final coAnimateur = idCompte != null && idCompte == contexte.coAnimateur.value;
    final pisteMicro = p.audioTrackPublications
        .where((t) => t.source == TrackSource.microphone)
        .firstOrNull;
    final microActif = pisteMicro != null && !pisteMicro.muted;
    return _Ligne(
      nom: contexte.nom(p),
      parle: p.isSpeaking,
      microCoupe: !microActif,
      coAnimateur: coAnimateur,
      actions: droits.peutAnimer
          ? [
              if (droits.estOrganisateur && idCompte != null)
                _Action(
                  icone: coAnimateur
                      ? Icons.remove_moderator_outlined
                      : Icons.add_moderator_outlined,
                  libelle: coAnimateur
                      ? "Retirer ses droits d'animation"
                      : "Lui donner les droits d'animation",
                  surAppui: () => contexte.surAnimation(p),
                ),
              if (microActif)
                _Action(
                  icone: Icons.mic_off_rounded,
                  libelle: 'Couper son micro',
                  surAppui: () => contexte.surCouperMicro(p),
                ),
              _Action(
                icone: Icons.person_remove_alt_1_rounded,
                libelle: 'Retirer de la salle',
                danger: true,
                surAppui: () => contexte.surRetirer(p),
              ),
            ]
          : const [],
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({
    required this.nom,
    required this.parle,
    required this.microCoupe,
    this.coAnimateur = false,
    this.actions = const [],
  });

  final String nom;
  final bool parle;
  final bool microCoupe;
  final bool coAnimateur;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(color: CouleursCnx.primaireVif, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              nom,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: parle ? FontWeight.w700 : FontWeight.w500,
                color: parle ? CouleursCnx.primaire : CouleursCnx.texte,
              ),
            ),
          ),
          if (microCoupe) ...[
            const SizedBox(width: 6),
            const Icon(Icons.mic_off_rounded, size: 16, color: CouleursCnx.erreur),
          ],
          if (coAnimateur) ...[
            const SizedBox(width: 6),
            const Tooltip(
              message:
                  'Co-animateur : peut couper un micro, retirer un participant et terminer la réunion',
              child: Icon(Icons.verified_user_rounded, size: 17, color: Color(0xFF3B82F6)),
            ),
          ],
          const Spacer(),
          ...actions,
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icone,
    required this.libelle,
    required this.surAppui,
    this.danger = false,
  });

  final IconData icone;
  final String libelle;
  final VoidCallback surAppui;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: libelle,
      onPressed: surAppui,
      visualDensity: VisualDensity.compact,
      icon: Icon(icone, size: 20, color: danger ? CouleursCnx.erreur : CouleursCnx.texte),
    );
  }
}
