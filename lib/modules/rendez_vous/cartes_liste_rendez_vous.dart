import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/theme/couleurs.dart';
import 'carte_rendez_vous.dart';
import 'modeles_rendez_vous.dart';
import 'regles_rendez_vous.dart';

// « Mer. 3 déc., 10:00 – 11:00 ».
String horaireCourt(RendezVous r) {
  final jour = FormatCnx.jourSemaine(r.debut);
  final majuscule = jour.isEmpty ? jour : jour[0].toUpperCase() + jour.substring(1);
  return '$majuscule ${FormatCnx.jourMois(r.debut)}, '
      '${FormatCnx.heure(r.debut)} – ${FormatCnx.heure(r.fin)}';
}

// Comme le détail (« Organisé par ») : le créateur du rendez-vous, sinon l'organisateur.
String _organisateur(RendezVous r) => r.nomCreateur ?? r.nomOrganisateur ?? 'Équipe CNX';

// Carte blanche d'un rendez-vous à venir, comme les cartes du tableau de bord :
// créateur, titre et statut, horaire et lieu ; « Rejoindre » pendant la visio.
// Toucher la carte ouvre le détail.
class CarteAVenir extends ConsumerWidget {
  const CarteAVenir({
    super.key,
    required this.rendezVous,
    required this.peutOuvrir,
    required this.peutRejoindre,
  });

  final RendezVous rendezVous;
  final bool peutOuvrir;
  final bool peutRejoindre;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = rendezVous;
    final rejoindre = peutRejoindre && estJoignable(r);
    void ouvrir() => context.push(Routes.versDetailRendezVous(r.id));

    final rayon = BorderRadius.circular(20);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: rayon,
        boxShadow: const [
          BoxShadow(color: Color(0x14111928), blurRadius: 14, offset: Offset(0, 4)),
        ],
      ),
      child: Material(
        color: CouleursCnx.surface,
        borderRadius: rayon,
        child: InkWell(
          borderRadius: rayon,
          onTap: peutOuvrir ? ouvrir : null,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _EnteteCarte(rendezVous: r),
                const SizedBox(height: 14),
                _InfoLigne(icone: Icons.schedule_rounded, texte: horaireCourt(r)),
                const SizedBox(height: 8),
                _InfoLigne(
                  icone: r.enLigne ? Icons.videocam_outlined : Icons.place_outlined,
                  texte: libelleLieu(r, avecAdresse: true),
                ),
                if (rejoindre) ...[
                  const SizedBox(height: 14),
                  _BoutonCarte(
                    libelle: 'Rejoindre',
                    principal: true,
                    surAppui: () => rejoindreVisio(context, ref, r),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EnteteCarte extends StatelessWidget {
  const _EnteteCarte({required this.rendezVous});

  final RendezVous rendezVous;

  @override
  Widget build(BuildContext context) {
    final r = rendezVous;
    return Row(
      children: [
        _Initiales(nom: _organisateur(r), taille: 46),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                r.titre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                [_organisateur(r), ?r.nomProjet].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        PastilleStatutRendezVous(statut: r.statut),
      ],
    );
  }
}

class _InfoLigne extends StatelessWidget {
  const _InfoLigne({required this.icone, required this.texte});

  final IconData icone;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icone, size: 18, color: CouleursCnx.primaire),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            texte,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14.5, color: CouleursCnx.texte),
          ),
        ),
      ],
    );
  }
}

class _BoutonCarte extends StatelessWidget {
  const _BoutonCarte({required this.libelle, required this.principal, required this.surAppui});

  final String libelle;
  final bool principal;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: FilledButton(
        onPressed: surAppui,
        style: FilledButton.styleFrom(
          backgroundColor: principal ? CouleursCnx.primaire : const Color(0xFFE8EDEA),
          foregroundColor: principal ? Colors.white : CouleursCnx.texte,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: Text(libelle),
      ),
    );
  }
}

// Ligne compacte (jour choisi, historique) : initiales, titre, organisateur et
// statut, date et heure à droite.
class LigneRendezVous extends StatelessWidget {
  const LigneRendezVous({super.key, required this.rendezVous, this.surAppui});

  final RendezVous rendezVous;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    final r = rendezVous;
    final annule = r.statut == 'cancelled';
    return InkWell(
      onTap: surAppui,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            _Initiales(nom: _organisateur(r), taille: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.titre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_organisateur(r)} · ${libelleStatutRendezVous(r.statut)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: annule ? CouleursCnx.erreur : CouleursCnx.texteSecondaire,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${FormatCnx.jourMois(r.debut)}\n${FormatCnx.heure(r.debut)}',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: CouleursCnx.texteSecondaire,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Initiales extends StatelessWidget {
  const _Initiales({required this.nom, required this.taille});

  final String nom;
  final double taille;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: taille,
      height: taille,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: CouleursCnx.primaireClair,
        borderRadius: BorderRadius.circular(taille * 0.3),
      ),
      child: Text(
        FormatCnx.initiales(nom),
        style: TextStyle(
          fontSize: taille * 0.32,
          fontWeight: FontWeight.w700,
          color: CouleursCnx.primaire,
        ),
      ),
    );
  }
}
