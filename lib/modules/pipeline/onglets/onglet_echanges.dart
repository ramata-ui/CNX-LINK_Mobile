import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../composants/etats_affichage.dart';
import '../../../composants/messages.dart';
import '../../../noyau/api/resultat.dart';
import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/theme/couleurs.dart';
import '../depot_pipeline.dart';
import '../modeles_pipeline.dart';

// Onglet « Échanges » : fil de discussion de l'affaire avec l'équipe CNX.
// Mes messages à droite en vert ; zone de saisie si le compte a le droit d'écrire.
class OngletEchanges extends ConsumerStatefulWidget {
  const OngletEchanges({super.key, required this.idDiscussion, required this.idUtilisateur, required this.peutEcrire});

  final int idDiscussion;
  final int idUtilisateur;
  final bool peutEcrire;

  @override
  ConsumerState<OngletEchanges> createState() => _OngletEchangesState();
}

class _OngletEchangesState extends ConsumerState<OngletEchanges> {
  final _saisie = TextEditingController();
  bool _envoiEnCours = false;

  @override
  void dispose() {
    _saisie.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    final texte = _saisie.text.trim();
    if (texte.isEmpty || _envoiEnCours) return;
    setState(() => _envoiEnCours = true);
    final resultat = await ref.read(depotPipelineProvider).envoyerMessage(widget.idDiscussion, texte);
    if (!mounted) return;
    setState(() => _envoiEnCours = false);
    switch (resultat) {
      case Succes():
        _saisie.clear();
        ref.invalidate(messagesProvider(widget.idDiscussion));
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(messagesProvider(widget.idDiscussion));

    return Column(
      children: [
        Expanded(
          child: AffichageAsynchrone(
            valeur: messages,
            surReessai: () => ref.invalidate(messagesProvider(widget.idDiscussion)),
            contenu: (messages) => RefreshIndicator(
              color: CouleursCnx.primaire,
              onRefresh: () => ref.refresh(messagesProvider(widget.idDiscussion).future),
              child: messages.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 60),
                        AffichageVide(
                          icone: Icons.forum_outlined,
                          titre: 'Aucun message',
                          texte: "Les échanges avec l'équipe CNX apparaîtront ici.",
                        ),
                      ],
                    )
                  : ListView.builder(
                      // Les plus récents en bas, comme une messagerie.
                      reverse: true,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      itemCount: messages.length,
                      itemBuilder: (_, index) {
                        final message = messages[messages.length - 1 - index];
                        return _Bulle(message: message, estMoi: message.idAuteur == widget.idUtilisateur);
                      },
                    ),
            ),
          ),
        ),
        if (widget.peutEcrire)
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            decoration: const BoxDecoration(
              color: CouleursCnx.surface,
              border: Border(top: BorderSide(color: CouleursCnx.bordure)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _saisie,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(hintText: 'Écrire un message…'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    tooltip: 'Envoyer',
                    onPressed: _envoiEnCours ? null : _envoyer,
                    style: IconButton.styleFrom(backgroundColor: CouleursCnx.primaire),
                    icon: _envoiEnCours
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.send_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Bulle extends StatelessWidget {
  const _Bulle({required this.message, required this.estMoi});

  final MessageProjet message;
  final bool estMoi;

  @override
  Widget build(BuildContext context) {
    final contenu = message.supprime
        ? 'Message supprimé'
        : message.contenu.isEmpty && message.nombrePiecesJointes > 0
            ? '📎 ${message.nombrePiecesJointes} pièce${message.nombrePiecesJointes > 1 ? 's' : ''} jointe${message.nombrePiecesJointes > 1 ? 's' : ''}'
            : message.contenu;
    final couleurTexte = estMoi ? Colors.white : CouleursCnx.texte;

    return Align(
      alignment: estMoi ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: estMoi ? CouleursCnx.primaire : CouleursCnx.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(estMoi ? 14 : 4),
            bottomRight: Radius.circular(estMoi ? 4 : 14),
          ),
          border: estMoi ? null : Border.all(color: const Color(0xFFEDEFF2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!estMoi)
              Text(message.nomAuteur, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: CouleursCnx.primaire)),
            Text(
              contenu,
              style: TextStyle(
                fontSize: 14,
                height: 1.35,
                color: couleurTexte,
                fontStyle: message.supprime ? FontStyle.italic : null,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${FormatCnx.date(message.date)} ${FormatCnx.heure(message.date)}${message.modifie ? ' · modifié' : ''}',
              style: TextStyle(fontSize: 11, color: estMoi ? const Color(0xFFD1FADF) : CouleursCnx.texteSecondaire),
            ),
          ],
        ),
      ),
    );
  }
}
