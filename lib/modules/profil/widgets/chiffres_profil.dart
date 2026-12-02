import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../noyau/session/privileges.dart';
import '../../../noyau/session/utilisateur.dart';
import '../../../noyau/theme/couleurs.dart';
import '../../pipeline/depot_pipeline.dart';
import '../../pipeline/regles_pipeline.dart';
import '../../support/depot_support.dart';
import '../../support/regles_support.dart';
import '../modeles_profil.dart';

// Trois tuiles teintées : requêtes créées, projets, membre depuis.
class ChiffresProfil extends ConsumerWidget {
  const ChiffresProfil({super.key, required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = utilisateur;
    // Compté ici, l'API n'a pas de total : requêtes créées par le compte, affaires à l'étape Projet.
    final requetes = u.peut('client.support')
        ? ref.watch(requetesProvider).value?.where((r) => estDeMoi(r, u)).length
        : null;
    // Seulement l'étape Projet : opportunités et offres ne sont pas des projets.
    final projets = u.peut('client.pipeline')
        ? ref.watch(affairesProvider).value?.where((a) => etapeDe(a) == EtapePipeline.projet).length
        : null;
    final depuis = u.creeLe == null
        ? '—'
        : '${u.creeLe!.month.toString().padLeft(2, '0')}/${u.creeLe!.year}';

    return Row(
      children: [
        _Tuile(
          libelle: 'Requêtes',
          valeur: requetes == null ? '—' : '$requetes',
          fond: const Color(0xFFFFF4EC),
          couleur: const Color(0xFFB4531F),
        ),
        const SizedBox(width: 8),
        _Tuile(
          libelle: 'Projets',
          valeur: projets == null ? '—' : '$projets',
          fond: CouleursCnx.primaireClair,
          couleur: const Color(0xFF0F5B36),
        ),
        const SizedBox(width: 8),
        _Tuile(
          libelle: 'Membre depuis',
          valeur: depuis,
          fond: Colors.white,
          couleur: const Color(0xFF3B4BB8),
        ),
      ],
    );
  }
}

class _Tuile extends StatelessWidget {
  const _Tuile({
    required this.libelle,
    required this.valeur,
    required this.fond,
    required this.couleur,
  });

  final String libelle;
  final String valeur;
  final Color fond;
  final Color couleur;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(libelle, maxLines: 1, style: TextStyle(fontSize: 12, color: couleur)),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              valeur,
              maxLines: 1,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );
}

// Jauge de complétion dans une carte blanche, avec les champs qui manquent.
class CompletionProfil extends StatelessWidget {
  const CompletionProfil({super.key, required this.utilisateur});

  final Utilisateur utilisateur;

  // Comme la jauge du site web : vert dès 80 %, orange dès 50 %, rouge en dessous.
  static Color _couleur(int pourcentage) => pourcentage >= 80
      ? CouleursCnx.primaireVif
      : pourcentage >= 50
      ? const Color(0xFFB4531F)
      : const Color(0xFFB53434);

  @override
  Widget build(BuildContext context) {
    final completion = utilisateur.completionProfil!;
    final manquants = utilisateur.champsManquants;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Profil complété',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '$completion %',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _couleur(completion),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: completion.clamp(0, 100) / 100,
              minHeight: 6,
              backgroundColor: const Color(0xFFEEF0F2),
              color: _couleur(completion),
            ),
          ),
          if (completion < 100 && manquants.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'À compléter : ${manquants.map((c) => libellesChampsCompletion[c] ?? c).join(', ')}',
              style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
            ),
          ],
        ],
      ),
    );
  }
}
