import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../composants/pastille_statut.dart';
import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';
import '../calculs_tableau_de_bord.dart';
import '../modeles_tableau_de_bord.dart';
import 'ligne_tableau.dart';
import 'section_tableau.dart';

// « Activités récentes » : derniers éléments créés, toutes sources confondues.
class ActivitesRecentes extends StatelessWidget {
  const ActivitesRecentes({super.key, required this.activites});

  final List<Activite> activites;

  // La source commence par le type d'élément (« Requête · Awa »).
  static IconData _icone(String source) {
    if (source.startsWith('Requête')) return Icons.support_agent_rounded;
    if (source.startsWith('Document')) return Icons.description_outlined;
    if (source.startsWith('Annonce')) return Icons.campaign_outlined;
    return Icons.work_outline_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final maintenant = DateTime.now();
    return SectionTableau(
      titre: 'Activités récentes',
      enfant: activites.isEmpty
          ? const TexteVide('Aucune activité récente.')
          : ListeTableau(
              lignes: [
                for (final activite in activites)
                  LigneTableau(
                    icone: _icone(activite.source),
                    couleur: activite.couleur,
                    titre: activite.titre,
                    sousTitre: activite.source,
                    droite: Text(
                      momentRelatif(activite.date, maintenant),
                      style: const TextStyle(fontSize: 11, color: CouleursCnx.texteSecondaire),
                    ),
                    surAppui: activite.chemin == null
                        ? null
                        : () => _ouvrir(context, activite.chemin!),
                  ),
              ],
            ),
    );
  }

  void _ouvrir(BuildContext context, String chemin) {
    const onglets = {Routes.pipeline, Routes.documents, Routes.rendezVous, Routes.profil};
    onglets.contains(chemin) ? context.go(chemin) : context.push(chemin);
  }
}

// « Requêtes récentes » : dernières requêtes envoyées ou reçues, avec « Voir tout ».
// Le numéro de ticket n'est pas affiché : le sujet suffit pour s'y retrouver.
class RequetesRecentes extends StatelessWidget {
  const RequetesRecentes({super.key, required this.requetes});

  final List<Requete> requetes;

  @override
  Widget build(BuildContext context) {
    return SectionTableau(
      titre: 'Requêtes récentes',
      action: LienVoirTout(surAppui: () => context.push(Routes.requetes)),
      enfant: requetes.isEmpty
          ? const TexteVide('Aucune requête pour le moment.')
          : ListeTableau(
              lignes: [
                for (final requete in requetes)
                  LigneTableau(
                    icone: Icons.support_agent_rounded,
                    couleur: CouleursCnx.primaire,
                    titre: requete.sujet.isEmpty ? 'Nouvelle requête' : requete.sujet,
                    sousTitre: [
                      requete.nomCreateur ?? 'Vous',
                      if (requete.creeLe != null) FormatCnx.date(requete.creeLe!),
                    ].join(' · '),
                    droite: PastilleStatut.requete(
                      cleStatut(requete.statut),
                      libelleStatutRequete(requete.statut),
                    ),
                    surAppui: () => context.push(Routes.versConversation(requete.id)),
                  ),
              ],
            ),
    );
  }
}
