import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../fournisseurs_noyau.dart';

enum EtatSession {
  // Lecture du stockage en cours, au lancement de l'application.
  inconnue,
  connectee,
  deconnectee,
}

// État global de la session, écouté par le routeur pour ses redirections.
// Le module authentification appelle ouvrir() après la connexion et fermer() à la déconnexion.
class SessionNotifier extends Notifier<EtatSession> {
  @override
  EtatSession build() {
    _verifierJetonEnregistre();
    return EtatSession.inconnue;
  }

  Future<void> _verifierJetonEnregistre() async {
    final jeton = await ref.read(stockageSecuriseProvider).lireJeton();
    state = jeton == null ? EtatSession.deconnectee : EtatSession.connectee;
  }

  Future<void> ouvrir({required String jeton, required String jetonRenouvellement}) async {
    await ref.read(stockageSecuriseProvider).enregistrerSession(
          jeton: jeton,
          jetonRenouvellement: jetonRenouvellement,
        );
    state = EtatSession.connectee;
  }

  Future<void> fermer() async {
    await ref.read(stockageSecuriseProvider).effacerSession();
    state = EtatSession.deconnectee;
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, EtatSession>(SessionNotifier.new);
