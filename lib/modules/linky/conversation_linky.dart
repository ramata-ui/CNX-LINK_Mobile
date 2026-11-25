import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import 'modeles_linky.dart';
import 'regles_linky.dart';

// Appel à Linky, même route que le site web : POST /assistant/ask.
class DepotLinky {
  const DepotLinky(this._dio);

  final Dio _dio;

  Future<Resultat<String>> poserQuestion(
    String message, {
    required List<Map<String, String>> historique,
    required String ecran,
  }) => appelerApi(() async {
    final reponse = await _dio.post<dynamic>(
      '/assistant/ask',
      data: {
        'message': message,
        if (historique.isNotEmpty) 'history': historique,
        'current_screen': ecran.length > longueurMaxEcran
            ? ecran.substring(0, longueurMaxEcran)
            : ecran,
      },
      // Le modèle de langue peut mettre du temps à répondre.
      options: Options(receiveTimeout: const Duration(seconds: 90)),
    );
    final donnees = reponse.data;
    final reponseLinky = donnees is Map
        ? (donnees['data'] is Map ? donnees['data']['reply'] : null)
        : null;
    return reponseLinky is String ? reponseLinky : '';
  });
}

final depotLinkyProvider = Provider<DepotLinky>((ref) => DepotLinky(ref.read(dioProvider)));

class EtatLinky {
  const EtatLinky({this.messages = const [], this.enAttente = false});

  final List<MessageLinky> messages;
  final bool enAttente;
}

// Conversation avec Linky : gardée tant que l'application est ouverte (fermer
// la fenêtre ne l'efface pas), vidée par « Nouvelle conversation » ou en
// changeant de compte. Toute la conversation est renvoyée à chaque question.
class ConversationLinky extends Notifier<EtatLinky> {
  @override
  EtatLinky build() {
    ref.watch(utilisateurConnecteProvider.select((u) => u.value?.id));
    return const EtatLinky();
  }

  // `chemin` : l'écran de l'application d'où la question est posée.
  Future<void> envoyer(String texte, {required String chemin}) async {
    final contenu = texte.trim();
    if (contenu.isEmpty || state.enAttente) return;
    await _demander(contenu, state.messages, chemin);
  }

  // Repose la dernière question restée sans réponse.
  Future<void> reessayer({required String chemin}) async {
    final messages = state.messages;
    if (state.enAttente || messages.isEmpty || !messages.last.estErreur) return;
    final index = messages.lastIndexWhere((m) => !m.deLinky);
    if (index < 0) return;
    await _demander(messages[index].contenu, messages.sublist(0, index), chemin);
  }

  void reinitialiser() => state = const EtatLinky();

  Future<void> _demander(String contenu, List<MessageLinky> precedents, String chemin) async {
    final question = MessageLinky(
      role: RoleMessageLinky.utilisateur,
      contenu: contenu.length > longueurMaxMessage
          ? contenu.substring(0, longueurMaxMessage)
          : contenu,
      heure: DateTime.now(),
    );
    state = EtatLinky(messages: [...precedents, question], enAttente: true);
    final resultat = await ref
        .read(depotLinkyProvider)
        .poserQuestion(
          question.contenu,
          historique: versHistorique(precedents),
          ecran: ecranWebDe(chemin),
        );
    if (!ref.mounted) return;
    final reponse = switch (resultat) {
      Succes(:final donnee) when donnee.trim().isNotEmpty => MessageLinky(
        role: RoleMessageLinky.assistant,
        contenu: donnee,
        heure: DateTime.now(),
      ),
      Succes() => MessageLinky(
        role: RoleMessageLinky.assistant,
        contenu: "Linky n'a pas pu répondre, réessayez.",
        heure: DateTime.now(),
        estErreur: true,
      ),
      Echec(:final erreur) => MessageLinky(
        role: RoleMessageLinky.assistant,
        contenu: erreur.message,
        heure: DateTime.now(),
        estErreur: true,
      ),
    };
    state = EtatLinky(messages: [...state.messages, reponse]);
  }
}

final conversationLinkyProvider = NotifierProvider<ConversationLinky, EtatLinky>(
  ConversationLinky.new,
);
