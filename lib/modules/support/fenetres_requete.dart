import 'package:flutter/material.dart';

import '../../noyau/theme/couleurs.dart';

// Fenêtres des actions sur une requête, communes au détail et au menu « ⋮ »
// de la conversation.

Future<bool> confirmerAnnulationRequete(BuildContext context) async {
  final confirme = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Annuler la requête'),
      content: const Text('Voulez-vous annuler cette requête ?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Retour')),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: CouleursCnx.erreur),
          child: const Text('Annuler la requête'),
        ),
      ],
    ),
  );
  return confirme ?? false;
}

Future<String?> demanderMotifRejet(BuildContext context) => showDialog<String>(
  context: context,
  builder: (_) => const FenetreTexte(
    titre: 'Rejeter la requête',
    libelle: 'Motif du rejet',
    indication: 'Expliquez pourquoi la requête est rejetée',
    bouton: 'Rejeter',
    danger: true,
  ),
);

Future<String?> demanderNoteTraitement(BuildContext context) => showDialog<String>(
  context: context,
  builder: (_) => const FenetreTexte(
    titre: 'Marquer comme traitée',
    libelle: 'Comment cette demande a-t-elle été traitée ?',
    indication: 'Ex. : correction appliquée, procédure expliquée…',
    bouton: 'Confirmer',
  ),
);

// Fenêtre avec un texte obligatoire ; renvoie null si l'utilisateur renonce.
class FenetreTexte extends StatefulWidget {
  const FenetreTexte({
    super.key,
    required this.titre,
    required this.libelle,
    required this.indication,
    required this.bouton,
    this.danger = false,
  });

  final String titre;
  final String libelle;
  final String indication;
  final String bouton;
  final bool danger;

  @override
  State<FenetreTexte> createState() => _FenetreTexteState();
}

class _FenetreTexteState extends State<FenetreTexte> {
  final _texte = TextEditingController();

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titre),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.libelle, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _texte,
            autofocus: true,
            minLines: 3,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: widget.indication),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        TextButton(
          onPressed: _texte.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, _texte.text.trim()),
          style: TextButton.styleFrom(
            foregroundColor: widget.danger ? CouleursCnx.erreur : CouleursCnx.primaire,
          ),
          child: Text(widget.bouton),
        ),
      ],
    );
  }
}
