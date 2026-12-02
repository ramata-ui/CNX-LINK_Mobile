import 'package:flutter/material.dart';

import 'regles_visio.dart';

typedef ReactionVisio = ({String id, String emoji, String nom});

// Les cinq réactions du site dans une pilule, au-dessus de la barre du bas.
class SelecteurReactions extends StatelessWidget {
  const SelecteurReactions({super.key, required this.surReaction});

  final ValueChanged<String> surReaction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xE6202C33),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final emoji in reactionsVisio)
            IconButton(
              tooltip: 'Réagir $emoji',
              onPressed: () => surReaction(emoji),
              icon: Text(emoji, style: const TextStyle(fontSize: 26)),
            ),
        ],
      ),
    );
  }
}

// Réactions reçues : bulles « emoji + prénom » qui montent puis s'effacent.
class BullesReactions extends StatelessWidget {
  const BullesReactions({super.key, required this.reactions});

  final List<ReactionVisio> reactions;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final r in reactions)
            TweenAnimationBuilder<double>(
              key: ValueKey(r.id),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 350),
              builder: (context, t, enfant) => Opacity(
                opacity: t,
                child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: enfant),
              ),
              child: Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(r.emoji, style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 6),
                    Text(
                      r.nom.split(' ').first,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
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
