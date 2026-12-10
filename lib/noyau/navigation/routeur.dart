import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../modules/accueil/ecran_tableau_de_bord.dart';
import '../../modules/annonces/ecran_annonces.dart';
import '../../modules/annonces/ecran_detail_annonce.dart';
import '../../modules/authentification/ecran_connexion.dart';
import '../../modules/authentification/ecran_demande_acces.dart';
import '../../modules/authentification/ecran_double_authentification.dart';
import '../../modules/authentification/ecran_mot_de_passe_oublie.dart';
import '../../modules/cnx_brand/ecran_cnx_brand.dart';
import '../../modules/demarrage/ecran_demarrage.dart';
import '../../modules/demarrage/ecran_presentation.dart';
import '../../modules/documentation/ecran_documentation.dart';
import '../../modules/documentation/ecran_module_documentation.dart';
import '../../modules/documents/ecran_documents.dart';
import '../../modules/linky/ecran_linky.dart';
import '../../modules/mes_demandes/ecran_detail_domaine.dart';
import '../../modules/mes_demandes/ecran_mes_demandes.dart';
import '../../modules/notifications/ecran_notifications.dart';
import '../../modules/pages_legales/ecran_page_legale.dart';
import '../../modules/pipeline/ecran_fiche_projet.dart';
import '../../modules/pipeline/ecran_pipeline.dart';
import '../../modules/pipeline/regles_pipeline.dart';
import '../../modules/profil/ecran_mes_informations.dart';
import '../../modules/profil/ecran_parametres.dart';
import '../../modules/profil/ecran_profil.dart';
import '../../modules/rendez_vous/ecran_detail_rendez_vous.dart';
import '../../modules/rendez_vous/ecran_historique_rendez_vous.dart';
import '../../modules/rendez_vous/ecran_prendre_rendez_vous.dart';
import '../../modules/rendez_vous/ecran_rendez_vous.dart';
import '../../modules/rendez_vous/ecran_salle_visio.dart';
import '../../modules/support/ecran_conversation_requete.dart';
import '../../modules/support/ecran_nouvelle_requete.dart';
import '../../modules/support/ecran_requete.dart';
import '../../modules/support/ecran_requetes.dart';
import '../../modules/support/modeles_support.dart';
import '../../modules/support/regles_support.dart';
import '../session/session.dart';
import 'coquille_principale.dart';
import 'routes.dart';

// Routeur de l'application. Les redirections suivent l'état de la session :
// sans session, seules les pages publiques sont accessibles ; avec une session,
// les pages publiques renvoient au tableau de bord.
final routeurProvider = Provider<GoRouter>((ref) {
  // GoRouter attend un Listenable pour réévaluer ses redirections.
  final changementSession = ValueNotifier(ref.read(sessionProvider));
  ref.listen(sessionProvider, (_, etat) => changementSession.value = etat);
  ref.onDispose(changementSession.dispose);

  return GoRouter(
    initialLocation: Routes.demarrage,
    refreshListenable: changementSession,
    redirect: (context, etat) => _rediriger(ref.read(sessionProvider), etat.matchedLocation),
    routes: [
      GoRoute(path: Routes.demarrage, builder: (_, _) => const EcranDemarrage()),
      GoRoute(path: Routes.presentation, builder: (_, _) => const EcranPresentation()),
      GoRoute(path: Routes.connexion, builder: (_, _) => const EcranConnexion()),
      // Ouvert depuis la connexion avec le jeton temporaire ; sans lui, retour à la connexion.
      GoRoute(
        path: Routes.doubleAuthentification,
        redirect: (_, etat) =>
            etat.extra is ({String jetonTemporaire, bool resterConnecte}) ? null : Routes.connexion,
        builder: (_, etat) {
          final donnees = etat.extra! as ({String jetonTemporaire, bool resterConnecte});
          return EcranDoubleAuthentification(
            jetonTemporaire: donnees.jetonTemporaire,
            resterConnecte: donnees.resterConnecte,
          );
        },
      ),
      GoRoute(path: Routes.motDePasseOublie, builder: (_, _) => const EcranMotDePasseOublie()),
      GoRoute(path: Routes.demandeAcces, builder: (_, _) => const EcranDemandeAcces()),
      GoRoute(
        path: Routes.pageLegale,
        builder: (_, etat) => EcranPageLegale(slug: etat.pathParameters['slug'] ?? ''),
      ),

      // Les cinq onglets du bas, une branche chacun, dans l'ordre de la barre :
      // posés côte à côte, ils défilent sous le doigt (voir coquille_principale.dart)
      // et chacun garde son état quand on passe à un autre.
      StatefulShellRoute(
        builder: (context, etat, coquille) =>
            CoquillePrincipale(cheminActuel: etat.matchedLocation, enfant: coquille),
        navigatorContainerBuilder: (context, coquille, onglets) =>
            PagesOnglets(coquille: coquille, onglets: onglets),
        branches: [
          // ?etape= : étape ouverte d'office ; la clé recrée l'écran quand elle change.
          _onglet(
            GoRoute(
              path: Routes.pipeline,
              pageBuilder: (_, etat) {
                final etape = EtapePipeline.values
                    .where((e) => e.name == etat.uri.queryParameters['etape'])
                    .firstOrNull;
                return NoTransitionPage(
                  child: EcranPipeline(key: ValueKey(etape), etapeInitiale: etape),
                );
              },
            ),
          ),
          _onglet(
            GoRoute(
              path: Routes.rendezVous,
              pageBuilder: (_, _) => const NoTransitionPage(child: EcranRendezVous()),
            ),
          ),
          _onglet(
            GoRoute(
              path: Routes.tableauDeBord,
              pageBuilder: (_, _) => const NoTransitionPage(child: EcranTableauDeBord()),
            ),
          ),
          _onglet(
            GoRoute(
              path: Routes.documents,
              pageBuilder: (_, _) => const NoTransitionPage(child: EcranDocuments()),
            ),
          ),
          _onglet(
            GoRoute(
              path: Routes.profil,
              pageBuilder: (_, _) => const NoTransitionPage(child: EcranProfil()),
            ),
          ),
        ],
      ),

      // Les routes fixes passent avant les routes à paramètre (/requetes/nouvelle avant /requetes/:id).
      // ?projet= : demande rattachée à un projet, depuis l'onglet Rendez-vous de sa fiche.
      GoRoute(
        path: Routes.prendreRendezVous,
        builder: (_, etat) => EcranPrendreRendezVous(
          idProjet: int.tryParse(etat.uri.queryParameters['projet'] ?? ''),
          idReferent: int.tryParse(etat.uri.queryParameters['referent'] ?? ''),
        ),
      ),
      GoRoute(
        path: Routes.historiqueRendezVous,
        builder: (_, _) => const EcranHistoriqueRendezVous(),
      ),
      GoRoute(
        path: Routes.salleVisio,
        builder: (_, etat) =>
            EcranSalleVisio(idRendezVous: int.tryParse(etat.pathParameters['id'] ?? '') ?? 0),
      ),
      GoRoute(
        path: Routes.detailRendezVous,
        builder: (_, etat) =>
            EcranDetailRendezVous(idRendezVous: int.tryParse(etat.pathParameters['id'] ?? '') ?? 0),
      ),
      GoRoute(
        path: Routes.ficheProjet,
        builder: (_, etat) =>
            EcranFicheProjet(idProjet: int.tryParse(etat.pathParameters['id'] ?? '') ?? 0),
      ),
      // ?onglet= : onglet ouvert d'office (attente, soumises, recues, cnxone) ;
      // ?recherche= : recherche déjà saisie.
      GoRoute(
        path: Routes.requetes,
        builder: (_, etat) => EcranRequetes(
          ongletInitial: OngletRequetes.values
              .where((o) => o.name == etat.uri.queryParameters['onglet'])
              .firstOrNull,
          rechercheInitiale: etat.uri.queryParameters['recherche'],
        ),
      ),
      // ?projet= : ouverte depuis une fiche projet, le projet est présélectionné.
      GoRoute(
        path: Routes.nouvelleRequete,
        // extra : demande pré-remplie depuis Mes demandes.
        builder: (_, etat) => EcranNouvelleRequete(
          idProjetInitial: int.tryParse(etat.uri.queryParameters['projet'] ?? ''),
          preRemplissage: etat.extra is PreRemplissageRequete
              ? etat.extra! as PreRemplissageRequete
              : null,
        ),
      ),
      GoRoute(
        path: Routes.messagerieRequete,
        builder: (_, etat) =>
            EcranConversationRequete(idRequete: int.tryParse(etat.pathParameters['id'] ?? '') ?? 0),
      ),
      GoRoute(
        path: Routes.conversation,
        builder: (_, etat) =>
            EcranRequete(idRequete: int.tryParse(etat.pathParameters['id'] ?? '') ?? 0),
      ),
      GoRoute(path: Routes.mesDemandes, builder: (_, _) => const EcranMesDemandes()),
      GoRoute(
        path: Routes.detailDomaine,
        builder: (_, etat) =>
            EcranDetailDomaine(idDomaine: int.tryParse(etat.pathParameters['id'] ?? '') ?? 0),
      ),
      GoRoute(
        path: Routes.annonces,
        builder: (_, etat) =>
            EcranAnnonces(moisEnCoursSeulement: etat.uri.queryParameters['periode'] == 'mois'),
      ),
      GoRoute(
        path: Routes.detailAnnonce,
        builder: (_, etat) => EcranDetailAnnonce(
          idAnnonce: int.tryParse(etat.pathParameters['id'] ?? '') ?? 0,
          surCommentaires: etat.uri.queryParameters['section'] == 'commentaires',
        ),
      ),
      GoRoute(path: Routes.notifications, builder: (_, _) => const EcranNotifications()),
      GoRoute(path: Routes.cnxBrand, builder: (_, _) => const EcranCnxBrand()),
      GoRoute(path: Routes.documentation, builder: (_, _) => const EcranDocumentation()),
      GoRoute(
        path: Routes.moduleDocumentation,
        builder: (_, etat) => EcranModuleDocumentation(idModule: etat.pathParameters['id'] ?? ''),
      ),
      GoRoute(path: Routes.mesInformations, builder: (_, _) => const EcranMesInformations()),
      GoRoute(path: Routes.securite, builder: (_, _) => const EcranParametres()),
      // Conversation avec Linky en plein écran, ouverte comme une discussion.
      GoRoute(
        path: Routes.linky,
        builder: (_, etat) =>
            EcranLinky(chemin: etat.uri.queryParameters['depuis'] ?? Routes.tableauDeBord),
      ),
    ],
  );
});

String? _rediriger(EtatSession session, String chemin) {
  final publique = Routes.publiques.contains(chemin);
  final legale = chemin.startsWith(Routes.prefixeLegal);

  switch (session) {
    case EtatSession.inconnue:
      return chemin == Routes.demarrage ? null : Routes.demarrage;
    // Pages légales : ouvertes depuis la connexion comme depuis l'application.
    case _ when legale:
      return null;
    case EtatSession.deconnectee:
      return publique ? null : Routes.connexion;
    case EtatSession.connectee:
      return publique ? Routes.tableauDeBord : null;
  }
}

// Onglet chargé dès l'ouverture : l'onglet voisin est déjà prêt quand on glisse vers lui.
StatefulShellBranch _onglet(GoRoute route) => StatefulShellBranch(preload: true, routes: [route]);
