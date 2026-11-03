import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/page_en_construction.dart';
import '../../modules/demarrage/ecran_demarrage.dart';
import '../session/session.dart';
import 'coquille_principale.dart';
import 'routes.dart';

// Routeur de l'application. Les redirections suivent l'état de la session :
// sans session, seules les pages publiques sont accessibles ; avec une session,
// les pages publiques renvoient au tableau de bord.
// Les PageEnConstruction seront remplacées par les vrais écrans, module par module.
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
      _page(Routes.presentation, 'Présentation'),
      _page(Routes.connexion, 'Connexion'),
      _page(Routes.doubleAuthentification, 'Double authentification'),
      _page(Routes.motDePasseOublie, 'Mot de passe oublié'),
      _page(Routes.demandeAcces, 'Demander un accès'),

      ShellRoute(
        builder: (context, etat, enfant) => CoquillePrincipale(cheminActuel: etat.matchedLocation, enfant: enfant),
        routes: [
          _onglet(Routes.tableauDeBord, 'Tableau de bord'),
          _onglet(Routes.pipeline, 'Pipeline'),
          _onglet(Routes.rendezVous, 'Rendez-vous'),
          _onglet(Routes.documents, 'Documents'),
          _onglet(Routes.profil, 'Profil'),
        ],
      ),

      // Les routes fixes passent avant les routes à paramètre (/requetes/nouvelle avant /requetes/:id).
      _page(Routes.prendreRendezVous, 'Prendre un rendez-vous'),
      _page(Routes.ficheProjet, 'Fiche projet'),
      _page(Routes.requetes, 'Requêtes'),
      _page(Routes.nouvelleRequete, 'Nouvelle requête'),
      _page(Routes.conversation, 'Conversation'),
      _page(Routes.mesDemandes, 'Mes demandes'),
      _page(Routes.annonces, 'Annonces'),
      _page(Routes.notifications, 'Notifications'),
      _page(Routes.cnxBrand, 'CNX Brand'),
      _page(Routes.mesInformations, 'Mes informations'),
      _page(Routes.securite, 'Notifications et sécurité'),
      _page(Routes.monEquipe, 'Mon équipe'),
    ],
  );
});

String? _rediriger(EtatSession session, String chemin) {
  final publique = Routes.publiques.contains(chemin);

  switch (session) {
    case EtatSession.inconnue:
      return chemin == Routes.demarrage ? null : Routes.demarrage;
    case EtatSession.deconnectee:
      return publique ? null : Routes.connexion;
    case EtatSession.connectee:
      return publique ? Routes.tableauDeBord : null;
  }
}

// Onglet de la barre du bas : sans animation de transition, comme une barre native.
GoRoute _onglet(String chemin, String titre) => GoRoute(
      path: chemin,
      pageBuilder: (_, _) => NoTransitionPage(child: PageEnConstruction(titre: titre)),
    );

GoRoute _page(String chemin, String titre) => GoRoute(
      path: chemin,
      builder: (_, _) => PageEnConstruction(titre: titre, avecRetour: true),
    );
