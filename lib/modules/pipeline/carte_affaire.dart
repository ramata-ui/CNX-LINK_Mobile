import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../composants/pastille_statut.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/theme/couleurs.dart';
import 'modeles_pipeline.dart';
import 'regles_pipeline.dart';

// Carte d'une affaire (maquette « 21 · Pipeline ») : initiales, nom, client et
// catégorie, flèche d'ouverture ; un bloc gris avec le budget (avec le droit,
// sinon la priorité) et le statut ; l'avancement ; l'échéance et l'équipe.
class CarteAffaire extends StatelessWidget {
  const CarteAffaire({super.key, required this.affaire, required this.voitBudget});

  final AffairePipeline affaire;
  final bool voitBudget;

  @override
  Widget build(BuildContext context) {
    final publiee = affaire.statutPublication == null || affaire.statutPublication == 'publie';
    final sousTitre = [affaire.client, affaire.categorie].whereType<String>().join(' · ');
    final pourcentage = affaire.pourcentage?.clamp(0, 100);
    final membres = affaire.membres.length;
    final pied = [
      'Échéance ${affaire.dateFin == null ? '—' : FormatCnx.date(affaire.dateFin)}',
      'Équipe : $membres membre${membres > 1 ? 's' : ''}',
    ].join(' · ');

    return Material(
      color: CouleursCnx.surface,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(Routes.versFicheProjet(affaire.id)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  AvatarAffaire(nom: affaire.client ?? affaire.nom, photo: affaire.photo),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          affaire.nom,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        if (sousTitre.isNotEmpty)
                          Text(
                            sousTitre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: CouleursCnx.texteSecondaire,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const _Fleche(),
                ],
              ),
              const SizedBox(height: 12),
              _BlocValeur(affaire: affaire, voitBudget: voitBudget),
              if (pourcentage != null) ...[
                const SizedBox(height: 12),
                _Avancement(pourcentage: pourcentage),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      pied,
                      style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
                    ),
                  ),
                  if (!publiee)
                    const PastilleStatut(
                      libelle: 'Brouillon',
                      fond: Color(0xFFFEF0E6),
                      texte: CouleursCnx.avertissement,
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

// Rond avec la photo du projet ; sans photo (ou pendant le chargement),
// les initiales du client (ou de l'affaire) sur fond teinté.
class AvatarAffaire extends StatelessWidget {
  const AvatarAffaire({super.key, required this.nom, this.photo, this.taille = 44});

  final String nom;
  final String? photo;
  final double taille;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: taille / 2,
      backgroundColor: CouleursCnx.primaireClair,
      foregroundImage: photo == null ? null : NetworkImage(photo!),
      onForegroundImageError: photo == null ? null : (_, _) {},
      child: Text(
        FormatCnx.initiales(nom),
        style: TextStyle(
          fontSize: taille * 0.34,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF0F5B36),
        ),
      ),
    );
  }
}

class _Fleche extends StatelessWidget {
  const _Fleche();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFE4E6EB)),
      ),
      child: const Icon(Icons.north_east_rounded, size: 18, color: CouleursCnx.texte),
    );
  }
}

class _BlocValeur extends StatelessWidget {
  const _BlocValeur({required this.affaire, required this.voitBudget});

  final AffairePipeline affaire;
  final bool voitBudget;

  @override
  Widget build(BuildContext context) {
    final couleurs = couleursStatut(affaire.statut);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6F5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  voitBudget ? 'Budget' : 'Priorité',
                  style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
                ),
                Text(
                  voitBudget ? montant(affaire.budget) : (affaire.priorite ?? 'Modérée'),
                  style: TextStyle(
                    fontSize: voitBudget ? 20 : 16,
                    fontWeight: FontWeight.w700,
                    color: voitBudget ? CouleursCnx.texte : couleurPriorite(affaire.priorite),
                  ),
                ),
              ],
            ),
          ),
          PastilleStatut(
            libelle: libelleStatut(affaire.statut),
            fond: couleurs.fond,
            texte: couleurs.texte,
          ),
        ],
      ),
    );
  }
}

class _Avancement extends StatelessWidget {
  const _Avancement({required this.pourcentage});

  final int pourcentage;

  @override
  Widget build(BuildContext context) {
    return Row(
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
        Text('$pourcentage %', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      ],
    );
  }
}
