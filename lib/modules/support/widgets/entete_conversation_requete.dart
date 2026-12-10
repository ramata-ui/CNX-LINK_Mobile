import 'package:flutter/material.dart';

import '../../../composants/entete.dart';
import '../../../noyau/theme/couleurs.dart';
import '../carte_requete.dart';
import '../modeles_support.dart';

// En-tête de la conversation (maquette « 17 ») : retour rond à gauche ; au
// centre l'objet de la requête, puis son numéro, l'interlocuteur et le statut
// en pastille ; à droite les boutons de la page (détail, actions).
class EnteteConversationRequete extends StatelessWidget {
  const EnteteConversationRequete({
    super.key,
    required this.requete,
    required this.interlocuteur,
    required this.surRetour,
    required this.actions,
  });

  final RequeteSupport? requete;
  final String? interlocuteur;
  final VoidCallback surRetour;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final r = requete;
    final details = [
      if (r != null && r.numero.isNotEmpty) '#${r.numero}',
      ?interlocuteur,
    ].join(' · ');
    return Material(
      color: CouleursCnx.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Row(
            children: [
              BoutonRond(icone: Icons.chevron_left_rounded, libelle: 'Retour', surAppui: surRetour),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      r == null ? 'Conversation' : (r.sujet.isEmpty ? 'Sans objet' : r.sujet),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                    if (r != null) ...[
                      const SizedBox(height: 3),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (details.isNotEmpty)
                            Flexible(
                              child: Text(
                                details,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: CouleursCnx.texteSecondaire,
                                ),
                              ),
                            ),
                          const SizedBox(width: 6),
                          PastilleStatutRequete(statut: r.statut),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}
