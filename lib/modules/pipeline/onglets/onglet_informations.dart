import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../composants/messages.dart';
import '../../../composants/pastille_statut.dart';
import '../../../noyau/api/resultat.dart';
import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/format/texte_html.dart';
import '../../../noyau/theme/couleurs.dart';
import '../depot_pipeline.dart';
import '../modeles_pipeline.dart';
import '../regles_pipeline.dart';
import 'bloc_fiche.dart';

// Onglet « Informations générales » : étape et statut, client, montant,
// avancement et phases, équipe mise en avant, description.
class OngletInformations extends ConsumerWidget {
  const OngletInformations({
    super.key,
    required this.affaire,
    required this.voitBudget,
    required this.voitPhases,
    required this.peutValiderOffre,
  });

  final AffairePipeline affaire;
  final bool voitBudget;
  final bool voitPhases;
  final bool peutValiderOffre;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phases = voitPhases
        ? ref.watch(phasesProvider(affaire.id)).value ?? const <Phase>[]
        : const <Phase>[];
    final sprints = voitPhases
        ? ref.watch(sprintsProvider(affaire.id)).value ?? const <SprintProjet>[]
        : const <SprintProjet>[];
    final pourcentage = avancement(affaire, sprints);
    final couleurs = couleursStatut(affaire.statut);
    final equipe = membresMisEnAvant(affaire.membres);
    final courante = phaseCourante(phases);

    final details = <(String, String)>[
      if (affaire.client != null) ('Client', affaire.client!),
      if (voitBudget) ('Montant', montant(affaire.budget)),
      if (affaire.categorie != null) ('Type de projet', affaire.categorie!),
      if (affaire.referent != null) ('Référent', '${affaire.referent} (équipe CNX Link)'),
      if (affaire.dateFin != null) ('Échéance', FormatCnx.dateLongue(affaire.dateFin!)),
      if (affaire.priorite != null) ('Priorité', affaire.priorite!),
    ];

    return ListeOnglet(
      surRechargement: () {
        ref.invalidate(phasesProvider(affaire.id));
        ref.invalidate(sprintsProvider(affaire.id));
        return ref.refresh(affaireProvider(affaire.id).future);
      },
      enfants: [
        if (affaire.photo != null) _PhotoProjet(adresse: affaire.photo!),
        if (peutValiderOffre) _ValidationOffre(affaire: affaire),
        BlocFiche(
          enfant: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    etapeDe(affaire).libelle.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                  const Spacer(),
                  PastilleStatut(
                    libelle: libelleStatut(affaire.statut),
                    fond: couleurs.fond,
                    texte: couleurs.texte,
                  ),
                ],
              ),
              for (final (libelle, valeur) in details)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 110,
                        child: Text(
                          libelle,
                          style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          valeur,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (pourcentage != null)
          BlocFiche(
            intitule: 'Progression — $pourcentage %${courante == null ? '' : ' · phase $courante'}',
            enfant: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pourcentage / 100,
                    minHeight: 8,
                    color: CouleursCnx.primaireVif,
                    backgroundColor: const Color(0xFFEEF0F2),
                  ),
                ),
                for (final phase in phases)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            phase.libelle,
                            style: const TextStyle(fontSize: 13, color: Color(0xFF354155)),
                          ),
                        ),
                        EtatColore(
                          libelle: libelleEtat(phase.statut),
                          couleur: couleurEtat(phase.statut),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (equipe.isNotEmpty)
          BlocFiche(
            intitule: 'Équipe assignée',
            enfant: Column(
              children: [
                for (final membre in equipe)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 17,
                          backgroundColor: CouleursCnx.fondAvatar,
                          child: Text(
                            FormatCnx.initiales(membre.nom),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: CouleursCnx.texteAvatar,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                membre.nom,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                              ),
                              if (membre.role != null)
                                Text(
                                  membre.role!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: CouleursCnx.texteSecondaire,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (affaire.description != null)
          BlocFiche(
            intitule: 'Description',
            enfant: Text(
              texteSansHtml(affaire.description!),
              style: const TextStyle(fontSize: 14, height: 1.45),
            ),
          ),
      ],
    );
  }
}

// Encadré « Valider l'offre » pour le client principal d'une offre.
class _ValidationOffre extends ConsumerStatefulWidget {
  const _ValidationOffre({required this.affaire});

  final AffairePipeline affaire;

  @override
  ConsumerState<_ValidationOffre> createState() => _ValidationOffreState();
}

class _ValidationOffreState extends ConsumerState<_ValidationOffre> {
  bool _enCours = false;

  Future<void> _valider() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Valider l'offre ?"),
        content: Text(
          "En validant « ${widget.affaire.nom} », vous acceptez l'offre de CNX 4.0. Elle devient un projet.",
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: CouleursCnx.primaire),
            child: const Text("Valider l'offre"),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) return;
    setState(() => _enCours = true);
    final resultat = await ref.read(depotPipelineProvider).validerOffre(widget.affaire.id);
    if (!mounted) return;
    setState(() => _enCours = false);
    switch (resultat) {
      case Succes():
        afficherMessage(context, 'Offre validée.');
        ref.invalidate(affaireProvider(widget.affaire.id));
        ref.invalidate(affairesProvider);
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CouleursCnx.primaireClair,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCFE9DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Cette offre attend votre validation',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Vous êtes le client principal : votre accord lance le projet.',
            style: TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _enCours ? null : _valider,
            icon: _enCours
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.verified_outlined),
            label: const Text("Valider l'offre"),
            style: FilledButton.styleFrom(
              backgroundColor: CouleursCnx.primaire,
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }
}

// Image de présentation du projet, en bandeau ; masquée si elle ne charge pas.
class _PhotoProjet extends StatelessWidget {
  const _PhotoProjet({required this.adresse});

  final String adresse;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.network(
        adresse,
        fit: BoxFit.cover,
        // Le cadre 16/9 n'entoure que l'image chargée : en cas d'erreur, rien ne reste.
        frameBuilder: (_, enfant, _, _) => AspectRatio(aspectRatio: 16 / 9, child: enfant),
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
        loadingBuilder: (_, enfant, progression) => progression == null
            ? enfant
            : const AspectRatio(
                aspectRatio: 16 / 9,
                child: ColoredBox(color: Color(0xFFF1F3F5)),
              ),
      ),
    );
  }
}
