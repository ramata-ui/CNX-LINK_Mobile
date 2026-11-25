import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../composants/pastille_statut.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/theme/couleurs.dart';
import 'modeles_pipeline.dart';
import 'regles_pipeline.dart';

// Carte d'une affaire dans la liste (maquette « Pipeline · Collaborateur ») :
// publication, client et catégorie, priorité, statut, échéance, avancement, équipe et montant.
class CarteAffaire extends StatelessWidget {
  const CarteAffaire({super.key, required this.affaire, required this.voitBudget});

  final AffairePipeline affaire;
  final bool voitBudget;

  @override
  Widget build(BuildContext context) {
    final publiee = affaire.statutPublication == null || affaire.statutPublication == 'publie';
    final couleurs = couleursStatut(affaire.statut);
    final sousTitre = [affaire.client, affaire.categorie].whereType<String>().join(' · ');
    final pourcentage = affaire.pourcentage?.clamp(0, 100);

    return Material(
      color: CouleursCnx.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFEDEFF2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(Routes.versFicheProjet(affaire.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      affaire.nom,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PastilleStatut(
                    libelle: publiee ? 'Publié' : 'Brouillon',
                    fond: publiee ? CouleursCnx.primaireClair : const Color(0xFFFEF0E6),
                    texte: publiee ? CouleursCnx.primaire : CouleursCnx.avertissement,
                  ),
                ],
              ),
              if (sousTitre.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  sousTitre,
                  style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                ),
              ],
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  color: const Color(0xFFEEF0F2),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Case(
                          intitule: 'Priorité',
                          enfant: Text(
                            affaire.priorite ?? 'Modérée',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: couleurPriorite(affaire.priorite),
                            ),
                          ),
                        ),
                        const SizedBox(width: 1),
                        _Case(
                          intitule: 'Statut',
                          enfant: Text(
                            libelleStatut(affaire.statut),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: couleurs.texte,
                            ),
                          ),
                        ),
                        const SizedBox(width: 1),
                        _Case(
                          intitule: 'Échéance',
                          enfant: Text(
                            affaire.dateFin == null ? '—' : FormatCnx.date(affaire.dateFin),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF354155),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (pourcentage != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: pourcentage / 100,
                          minHeight: 5,
                          color: CouleursCnx.primaireVif,
                          backgroundColor: const Color(0xFFEEF0F2),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$pourcentage %',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.group_outlined, size: 16, color: CouleursCnx.texteSecondaire),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Équipe : ${affaire.membres.length} membre${affaire.membres.length > 1 ? 's' : ''}',
                      style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                    ),
                  ),
                  if (voitBudget)
                    Text(
                      montant(affaire.budget),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Case extends StatelessWidget {
  const _Case({required this.intitule, required this.enfant});

  final String intitule;
  final Widget enfant;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        color: const Color(0xFFFAFBFB),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              intitule.toUpperCase(),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: Color(0xFF9AA3AF),
              ),
            ),
            const SizedBox(height: 3),
            enfant,
          ],
        ),
      ),
    );
  }
}
