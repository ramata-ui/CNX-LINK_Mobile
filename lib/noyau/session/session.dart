import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../fournisseurs_noyau.dart';

// Temps minimal d'affichage de l'écran de démarrage au lancement : le temps de
// voir le logo et « from CNX 4.0 », comme sur WhatsApp.
const dureeMinimaleDemarrage = Duration(milliseconds: 2500);

// Pendant une déconnexion, l'écran de démarrage reste seulement le temps qu'on le voie.
const dureeMinimaleDeconnexion = Duration(milliseconds: 1200);

enum EtatSession {
  // Lecture du stockage en cours au lancement, ou déconnexion en cours.
  inconnue,
  connectee,
  deconnectee,
}

// État global de la session, écouté par le routeur pour ses redirections.
// Le module authentification appelle ouvrir() après la connexion ; deconnecter() ferme la session.
class SessionNotifier extends Notifier<EtatSession> {
  @override
  EtatSession build() {
    _verifierJetonEnregistre();
    return EtatSession.inconnue;
  }

  // Une session gardée sans « Rester connecté » coché est effacée au lancement suivant.
  // L'écran de démarrage reste au moins dureeMinimaleDemarrage.
  Future<void> _verifierJetonEnregistre() async {
    final stockage = ref.read(stockageSecuriseProvider);
    final (jeton, _) = await (
      stockage.lireJeton(),
      Future<void>.delayed(dureeMinimaleDemarrage),
    ).wait;
    if (jeton != null && !await ref.read(preferencesLocalesProvider).resterConnecte()) {
      await stockage.effacerSession();
      state = EtatSession.deconnectee;
      return;
    }
    state = jeton == null ? EtatSession.deconnectee : EtatSession.connectee;
  }

  Future<void> ouvrir({
    required String jeton,
    required String jetonRenouvellement,
    required bool resterConnecte,
  }) async {
    await ref
        .read(stockageSecuriseProvider)
        .enregistrerSession(jeton: jeton, jetonRenouvellement: jetonRenouvellement);
    await ref.read(preferencesLocalesProvider).enregistrerResterConnecte(resterConnecte);
    state = EtatSession.connectee;
  }

  // Déconnexion volontaire : prévient le serveur (POST /logout) puis efface la session.
  // Une erreur réseau n'empêche pas la déconnexion sur le téléphone.
  // Pendant la déconnexion, la session repasse « inconnue » : le routeur affiche
  // l'écran de démarrage (logo qui tourne), au moins une seconde pour qu'on le voie.
  Future<void> deconnecter() async {
    state = EtatSession.inconnue;
    await Future.wait([_prevenirServeur(), Future<void>.delayed(dureeMinimaleDeconnexion)]);
    await fermer();
  }

  Future<void> _prevenirServeur() async {
    try {
      await ref.read(dioProvider).post<void>('/logout');
    } on DioException {
      // Le jeton expirera de lui-même côté serveur.
    }
  }

  // Efface la session locale sans appeler le serveur (jeton expiré, refus du renouvellement).
  Future<void> fermer() async {
    await ref.read(stockageSecuriseProvider).effacerSession();
    state = EtatSession.deconnectee;
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, EtatSession>(SessionNotifier.new);
