import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../composants/messages.dart';
import '../../composants/pastille_statut.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/theme/couleurs.dart';
import 'modeles_rendez_vous.dart';
import 'regles_rendez_vous.dart';

class PastilleStatutRendezVous extends StatelessWidget {
  const PastilleStatutRendezVous({super.key, required this.statut});

  final String statut;

  @override
  Widget build(BuildContext context) {
    final (fond, texte) = couleursStatutRendezVous(statut);
    return PastilleStatut(libelle: libelleStatutRendezVous(statut), fond: fond, texte: texte);
  }
}

// Ligne d'un rendez-vous : jour, titre, heure et lieu, statut.
class CarteRendezVous extends StatelessWidget {
  const CarteRendezVous({super.key, required this.rendezVous, this.surAppui});

  final RendezVous rendezVous;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CouleursCnx.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: surAppui,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEDEFF2)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: CouleursCnx.primaireClair,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Text(
                      FormatCnx.jourSemaine(rendezVous.debut).toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: CouleursCnx.primaire,
                      ),
                    ),
                    Text(
                      '${rendezVous.debut.day}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rendezVous.titre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${FormatCnx.jourMois(rendezVous.debut)} · ${FormatCnx.heure(rendezVous.debut)} · ${libelleLieu(rendezVous)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
                    ),
                    if (rendezVous.nomProjet != null)
                      Text(
                        rendezVous.nomProjet!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PastilleStatutRendezVous(statut: rendezVous.statut),
            ],
          ),
        ),
      ),
    );
  }
}

// Ouvre la visio : Google Meet dans son application ou le navigateur, la visio
// CNX-LINK dans la salle de l'application.
Future<void> rejoindreVisio(BuildContext context, WidgetRef ref, RendezVous rendezVous) async {
  if (rendezVous.outilVisio == 'google_meet') {
    final lien = Uri.tryParse(rendezVous.lienGoogleMeet ?? '');
    final ouvert = lien != null && await launchUrl(lien, mode: LaunchMode.externalApplication);
    if (!ouvert && context.mounted) {
      afficherMessage(context, "Impossible d'ouvrir le lien Google Meet.", erreur: true);
    }
    return;
  }
  await context.push(Routes.versSalleVisio(rendezVous.id));
}

// Bandeau « Rejoindre votre RDV », de l'heure de début jusqu'à la fin d'un rendez-vous en ligne confirmé.
class BandeauRejoindre extends ConsumerWidget {
  const BandeauRejoindre({super.key, required this.rendezVous});

  final RendezVous rendezVous;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: CouleursCnx.primaireVif,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => rejoindreVisio(context, ref, rendezVous),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: Color(0x33FFFFFF),
                child: Icon(Icons.videocam_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Rejoindre votre RDV',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      rendezVous.titre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
