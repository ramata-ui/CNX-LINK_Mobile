import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/exceptions_reseau.dart';
import '../api/resultat.dart';
import '../fournisseurs_noyau.dart';
import 'session.dart';
import 'utilisateur.dart';

// Profil de l'utilisateur connecté, relu sur GET /users/me à chaque ouverture de session.
// Vaut null quand personne n'est connecté.
class UtilisateurConnecteNotifier extends AsyncNotifier<Utilisateur?> {
  @override
  Future<Utilisateur?> build() async {
    if (ref.watch(sessionProvider) != EtatSession.connectee) return null;

    final dio = ref.read(dioProvider);
    final resultat = await appelerApi(() async {
      final reponse = await dio.get<Map<String, dynamic>>('/users/me');
      return Utilisateur.depuisJson(reponse.data!['data'] as Map<String, dynamic>);
    });
    return resultat.deballer();
  }

  // Relit le profil, par exemple après une modification de « Mes informations ».
  // L'ancien profil reste affiché pendant la lecture ; une erreur le garde aussi.
  Future<void> recharger() async {
    final nouveau = await AsyncValue.guard(build);
    if (nouveau.hasValue) state = nouveau;
  }
}

final utilisateurConnecteProvider =
    AsyncNotifierProvider<UtilisateurConnecteNotifier, Utilisateur?>(
      UtilisateurConnecteNotifier.new,
    );
