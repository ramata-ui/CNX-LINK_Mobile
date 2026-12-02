import 'package:flutter/material.dart';

import '../../noyau/theme/couleurs.dart';

// Sujet LiveKit des messages écrits, le même que le site web : les messages
// passent entre l'appli et le navigateur.
const sujetDiscussionVisio = 'chat';

typedef MessageVisio = ({String id, String nom, String texte, bool estDeMoi});

// Ouvre la discussion de la réunion par-dessus la visio. La liste suit les
// messages qui arrivent pendant qu'elle est ouverte.
Future<void> ouvrirDiscussionVisio(
  BuildContext context, {
  required ValueNotifier<List<MessageVisio>> messages,
  required Future<bool> Function(String texte) surEnvoi,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: CouleursCnx.surface,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (_) => FractionallySizedBox(
    heightFactor: 0.7,
    child: _FeuilleDiscussion(messages: messages, surEnvoi: surEnvoi),
  ),
);

class _FeuilleDiscussion extends StatefulWidget {
  const _FeuilleDiscussion({required this.messages, required this.surEnvoi});

  final ValueNotifier<List<MessageVisio>> messages;
  final Future<bool> Function(String texte) surEnvoi;

  @override
  State<_FeuilleDiscussion> createState() => _FeuilleDiscussionState();
}

class _FeuilleDiscussionState extends State<_FeuilleDiscussion> {
  final _champ = TextEditingController();
  bool _envoiEnCours = false;

  @override
  void dispose() {
    _champ.dispose();
    super.dispose();
  }

  // Le champ garde le texte si l'envoi échoue, comme sur le site.
  Future<void> _envoyer() async {
    final texte = _champ.text.trim();
    if (texte.isEmpty || _envoiEnCours) return;
    setState(() => _envoiEnCours = true);
    final envoye = await widget.surEnvoi(texte);
    if (!mounted) return;
    setState(() => _envoiEnCours = false);
    if (envoye) _champ.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Row(
              children: [
                Text('Discussion', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: widget.messages,
              builder: (context, liste, _) => liste.isEmpty
                  ? const Center(
                      child: Text(
                        'Aucun message pour l’instant.',
                        style: TextStyle(color: CouleursCnx.texteSecondaire),
                      ),
                    )
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: liste.length,
                      itemBuilder: (_, i) => _Bulle(message: liste[liste.length - 1 - i]),
                    ),
            ),
          ),
          _Saisie(champ: _champ, envoiEnCours: _envoiEnCours, surEnvoi: _envoyer),
        ],
      ),
    );
  }
}

// Mes messages à droite en vert, ceux des autres à gauche avec leur nom.
class _Bulle extends StatelessWidget {
  const _Bulle({required this.message});

  final MessageVisio message;

  @override
  Widget build(BuildContext context) {
    final moi = message.estDeMoi;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: moi ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (!moi)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 2),
              child: Text(
                message.nom,
                style: const TextStyle(fontSize: 11.5, color: CouleursCnx.texteSecondaire),
              ),
            ),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: moi ? CouleursCnx.primaire : const Color(0xFFF1F3F5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text(
                  message.texte,
                  style: TextStyle(fontSize: 14.5, color: moi ? Colors.white : CouleursCnx.texte),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Saisie extends StatelessWidget {
  const _Saisie({required this.champ, required this.envoiEnCours, required this.surEnvoi});

  final TextEditingController champ;
  final bool envoiEnCours;
  final VoidCallback surEnvoi;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 10, 10),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: champ,
                autofocus: true,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => surEnvoi(),
                decoration: InputDecoration(
                  hintText: 'Écrire un message…',
                  filled: true,
                  fillColor: const Color(0xFFF1F3F5),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton.filled(
              tooltip: 'Envoyer',
              onPressed: envoiEnCours ? null : surEnvoi,
              style: IconButton.styleFrom(backgroundColor: CouleursCnx.primaire),
              icon: envoiEnCours
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}
