// Messages du chat Linky, comme sur le site web (fonctionnalites/assistant/types/assistant.ts).

// Limites imposées par le serveur (POST /assistant/ask).
const longueurMaxMessage = 2000;
const maxToursHistorique = 20;
const longueurMaxEcran = 255;

enum RoleMessageLinky { utilisateur, assistant }

class MessageLinky {
  const MessageLinky({
    required this.role,
    required this.contenu,
    required this.heure,
    this.estErreur = false,
  });

  final RoleMessageLinky role;
  final String contenu;
  final DateTime heure;

  // Vrai pour un message d'erreur affiché à la place d'une vraie réponse.
  final bool estErreur;

  bool get deLinky => role == RoleMessageLinky.assistant;
}

// Tours déjà échangés, au format attendu par `history` : jamais les messages
// d'erreur, qui ne sont pas de vrais tours. Le serveur ne garde rien entre deux
// questions, c'est l'application qui lui renvoie la conversation.
List<Map<String, String>> versHistorique(List<MessageLinky> messages) {
  final vrais = messages.where((m) => !m.estErreur).toList();
  final derniers = vrais.length > maxToursHistorique
      ? vrais.sublist(vrais.length - maxToursHistorique)
      : vrais;
  return [
    for (final m in derniers)
      {
        'role': m.deLinky ? 'assistant' : 'user',
        'content': m.contenu.length > longueurMaxMessage
            ? m.contenu.substring(0, longueurMaxMessage)
            : m.contenu,
      },
  ];
}
