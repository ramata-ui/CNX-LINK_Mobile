import 'package:flutter/material.dart';

import '../../../composants/pastille_statut.dart';
import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/theme/couleurs.dart';
import '../carte_affaire.dart';
import '../modeles_pipeline.dart';
import '../regles_pipeline.dart';

// Carte résumé en haut de la fiche (maquette « 22 · Fiche projet ») : initiales,
// nom, client, statut et priorité, puis budget (avec le droit) et échéance,
// et l'avancement. Compacte, pour laisser la place aux onglets dessous.
class ResumeAffaire extends StatelessWidget {
  const ResumeAffaire({super.key, required this.affaire, required this.voitBudget});

  final AffairePipeline affaire;
  final bool voitBudget;

  @override
  Widget build(BuildContext context) {
    final couleurs = couleursStatut(affaire.statut);
    final sousTitre = [affaire.client, affaire.categorie].whereType<String>().join(' · ');
    final pourcentage = affaire.pourcentage?.clamp(0, 100);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AvatarAffaire(nom: affaire.client ?? affaire.nom, taille: 50),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      affaire.nom,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    if (sousTitre.isNotEmpty)
                      Text(
                        sousTitre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                      ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        PastilleStatut(
                          libelle: libelleStatut(affaire.statut),
                          fond: couleurs.fond,
                          texte: couleurs.texte,
                        ),
                        if (affaire.priorite != null)
                          PastilleStatut(
                            libelle: 'Priorité ${affaire.priorite!.toLowerCase()}',
                            fond: Colors.white,
                            texte: couleurPriorite(affaire.priorite),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (voitBudget) ...[
                _Case(intitule: 'Budget', valeur: montant(affaire.budget)),
                const SizedBox(width: 8),
              ],
              _Case(
                intitule: 'Échéance',
                valeur: affaire.dateFin == null ? '—' : FormatCnx.date(affaire.dateFin),
              ),
            ],
          ),
          if (pourcentage != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  'Avancement',
                  style: TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: pourcentage / 100,
                      minHeight: 6,
                      color: CouleursCnx.primaire,
                      backgroundColor: const Color(0xFFEEF0F3),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '$pourcentage %',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Case extends StatelessWidget {
  const _Case({required this.intitule, required this.valeur});

  final String intitule;
  final String valeur;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F6F5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              intitule,
              style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                valeur,
                maxLines: 1,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
