import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../composants/pastille_statut.dart';
import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';
import '../calculs_tableau_de_bord.dart';
import '../modeles_tableau_de_bord.dart';
import 'section_tableau.dart';

// « Activités récentes » : derniers éléments créés, toutes sources confondues.
class ActivitesRecentes extends StatelessWidget {
  const ActivitesRecentes({super.key, required this.activites});

  final List<Activite> activites;

  @override
  Widget build(BuildContext context) {
    final maintenant = DateTime.now();
    return SectionTableau(
      titre: 'Activités récentes',
      avecMarge: false,
      enfant: activites.isEmpty
          ? const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TexteVide('Aucune activité récente.'),
            )
          : Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                children: [
                  for (final activite in activites)
                    InkWell(
                      onTap: activite.chemin == null
                          ? null
                          : () => _ouvrir(context, activite.chemin!),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(top: 6),
                              decoration: BoxDecoration(
                                color: activite.couleur,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activite.titre,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    activite.source,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: CouleursCnx.texteSecondaire,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              momentRelatif(activite.date, maintenant),
                              style: const TextStyle(
                                fontSize: 12,
                                color: CouleursCnx.texteSecondaire,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  void _ouvrir(BuildContext context, String chemin) {
    const onglets = {Routes.pipeline, Routes.documents, Routes.rendezVous, Routes.profil};
    onglets.contains(chemin) ? context.go(chemin) : context.push(chemin);
  }
}

// « Requêtes récentes » : dernières requêtes envoyées ou reçues, avec « Voir tout ».
class RequetesRecentes extends StatelessWidget {
  const RequetesRecentes({super.key, required this.requetes});

  final List<Requete> requetes;

  @override
  Widget build(BuildContext context) {
    return SectionTableau(
      titre: 'Requêtes récentes',
      avecMarge: false,
      action: TextButton(
        onPressed: () => context.push(Routes.requetes),
        style: TextButton.styleFrom(foregroundColor: CouleursCnx.primaire),
        child: const Text('Voir tout', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      enfant: requetes.isEmpty
          ? const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TexteVide('Aucune requête pour le moment.'),
            )
          : Column(
              children: [
                for (final requete in requetes)
                  InkWell(
                    onTap: () => context.push(Routes.versConversation(requete.id)),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: Color(0xFFF1F2F4))),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  requete.numero ?? '—',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: CouleursCnx.primaire,
                                  ),
                                ),
                              ),
                              PastilleStatut.requete(
                                cleStatut(requete.statut),
                                libelleStatutRequete(requete.statut),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            requete.sujet,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              requete.nomCreateur ?? 'Vous',
                              if (requete.creeLe != null) FormatCnx.dateLongue(requete.creeLe!),
                            ].join(' · '),
                            style: const TextStyle(
                              fontSize: 13,
                              color: CouleursCnx.texteSecondaire,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
