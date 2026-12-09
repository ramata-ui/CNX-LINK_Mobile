import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../composants/etats_affichage.dart';
import '../../../composants/messages.dart';
import '../../../noyau/api/resultat.dart';
import '../../../noyau/fichiers/drive.dart';
import '../../../noyau/fichiers/gestion_fichiers.dart';
import '../../../noyau/format/format_cnx.dart';
import '../../../noyau/theme/couleurs.dart';
import '../depot_pipeline.dart';
import '../modeles_pipeline.dart';

// Droits du compte dans les échanges, un par action comme sur le site web.
class DroitsEchanges {
  const DroitsEchanges({
    required this.ecrire,
    required this.joindre,
    required this.telecharger,
    required this.modifierSiens,
    required this.supprimerSiens,
  });

  final bool ecrire;
  final bool joindre;
  final bool telecharger;
  final bool modifierSiens;
  final bool supprimerSiens;
}

// Onglet « Échanges » : fil de discussion de l'affaire avec l'équipe CNX.
// Mes messages à droite en vert. Selon les droits : écrire, joindre des fichiers,
// télécharger les pièces jointes, modifier ou supprimer ses messages (appui long).
class OngletEchanges extends ConsumerStatefulWidget {
  const OngletEchanges({
    super.key,
    required this.idDiscussion,
    required this.idUtilisateur,
    required this.droits,
  });

  final int idDiscussion;
  final int idUtilisateur;
  final DroitsEchanges droits;

  @override
  ConsumerState<OngletEchanges> createState() => _OngletEchangesState();
}

class _OngletEchangesState extends ConsumerState<OngletEchanges> {
  final _saisie = TextEditingController();
  final List<File> _fichiers = [];

  // Documents du Drive rattachés par leur id, jamais copiés.
  final List<({int id, String nom})> _documentsDrive = [];
  MessageProjet? _enModification;
  bool _envoiEnCours = false;

  @override
  void dispose() {
    _saisie.dispose();
    super.dispose();
  }

  void _recharger() => ref.invalidate(messagesProvider(widget.idDiscussion));

  void _signalerSiEchec(Resultat<void> resultat) {
    if (resultat case Echec(:final erreur)) afficherMessage(context, erreur.message, erreur: true);
  }

  Future<void> _joindre() async {
    // Téléphone ou Drive CNX LINK, comme « Joindre un fichier » du site web.
    final choisis = await choisirPiecesJointes(context, ref);
    if (choisis == null || !mounted) return;
    final noms = {
      for (final d in await ref.read(documentsDriveProvider.future)) ?d.idDocument: d.nom,
    };
    setState(() {
      _fichiers.addAll(choisis.fichiers);
      _documentsDrive.addAll([
        for (final id in choisis.idsDrive) (id: id, nom: noms[id] ?? 'Document'),
      ]);
    });
  }

  Future<void> _envoyer() async {
    final texte = _saisie.text.trim();
    if (_envoiEnCours || (texte.isEmpty && _fichiers.isEmpty && _documentsDrive.isEmpty)) return;
    setState(() => _envoiEnCours = true);
    final depot = ref.read(depotPipelineProvider);
    final resultat = _enModification != null
        ? await depot.modifierMessage(_enModification!.id, texte)
        : await depot.envoyerMessage(
            widget.idDiscussion,
            texte,
            fichiers: List.of(_fichiers),
            documentsDrive: List.of(_documentsDrive),
          );
    if (!mounted) return;
    setState(() => _envoiEnCours = false);
    if (resultat is Succes) {
      _saisie.clear();
      setState(() {
        _fichiers.clear();
        _documentsDrive.clear();
        _enModification = null;
      });
      _recharger();
    }
    _signalerSiEchec(resultat);
  }

  Future<void> _ouvrirPiece(PieceJointe piece) async {
    final resultat = await ref
        .read(gestionFichiersProvider)
        .ouvrir(adresses: piece.adresses, nom: piece.nom);
    if (mounted) _signalerSiEchec(resultat);
  }

  // Appui long sur un de mes messages : modifier ou supprimer, selon les droits.
  Future<void> _actionsMessage(MessageProjet message) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.droits.modifierSiens && message.contenu.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Modifier le message'),
                onTap: () => Navigator.pop(context, 'modifier'),
              ),
            if (widget.droits.supprimerSiens)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: CouleursCnx.erreur),
                title: const Text(
                  'Supprimer le message',
                  style: TextStyle(color: CouleursCnx.erreur),
                ),
                onTap: () => Navigator.pop(context, 'supprimer'),
              ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'modifier') {
      setState(() {
        _enModification = message;
        _fichiers.clear();
        _documentsDrive.clear();
      });
      _saisie.text = message.contenu;
    } else if (action == 'supprimer' && await _confirmerSuppression()) {
      final resultat = await ref.read(depotPipelineProvider).supprimerMessage(message.id);
      if (!mounted) return;
      _signalerSiEchec(resultat);
      _recharger();
    }
  }

  Future<bool> _confirmerSuppression() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce message ?'),
        content: const Text('Il restera dans le fil avec la mention « Message supprimé ».'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: CouleursCnx.erreur),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    return confirme ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(messagesProvider(widget.idDiscussion));
    final peutAgirSurSiens = widget.droits.modifierSiens || widget.droits.supprimerSiens;

    return Column(
      children: [
        Expanded(
          child: AffichageAsynchrone(
            formeChargement: FormeSquelette.conversation,
            valeur: messages,
            surReessai: _recharger,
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
                      // Les plus récents en bas, comme une messagerie. Avec peu
                      // de messages, le fil commence en haut, sans vide au-dessus.
                      reverse: true,
                      shrinkWrap: true,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      itemCount: messages.length,
                      itemBuilder: (_, index) {
                        final message = messages[messages.length - 1 - index];
                        final estMoi = message.idAuteur == widget.idUtilisateur;
                        return _Bulle(
                          message: message,
                          estMoi: estMoi,
                          surPiece: widget.droits.telecharger ? _ouvrirPiece : null,
                          surAppuiLong: estMoi && peutAgirSurSiens && !message.supprime
                              ? () => _actionsMessage(message)
                              : null,
                        );
                      },
                    ),
            ),
          ),
        ),
        if (widget.droits.ecrire) _zoneSaisie(),
      ],
    );
  }

  Widget _zoneSaisie() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      decoration: const BoxDecoration(
        color: CouleursCnx.surface,
        border: Border(top: BorderSide(color: CouleursCnx.bordure)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_enModification != null)
              Row(
                children: [
                  const Icon(Icons.edit_outlined, size: 16, color: CouleursCnx.primaire),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Modification du message',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _enModification = null;
                      _saisie.clear();
                    }),
                    child: const Text('Annuler'),
                  ),
                ],
              ),
            if (_fichiers.isNotEmpty || _documentsDrive.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final fichier in _fichiers)
                    InputChip(
                      label: Text(fichier.uri.pathSegments.last, overflow: TextOverflow.ellipsis),
                      avatar: const Icon(Icons.attach_file_rounded, size: 16),
                      onDeleted: () => setState(() => _fichiers.remove(fichier)),
                    ),
                  for (final document in _documentsDrive)
                    InputChip(
                      label: Text(document.nom, overflow: TextOverflow.ellipsis),
                      avatar: const Icon(Icons.folder_shared_outlined, size: 16),
                      onDeleted: () => setState(() => _documentsDrive.remove(document)),
                    ),
                ],
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (widget.droits.joindre && _enModification == null)
                  IconButton(
                    tooltip: 'Joindre un fichier',
                    onPressed: _envoiEnCours ? null : _joindre,
                    icon: const Icon(Icons.attach_file_rounded, color: CouleursCnx.texteSecondaire),
                  ),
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
                  tooltip: _enModification != null ? 'Enregistrer' : 'Envoyer',
                  onPressed: _envoiEnCours ? null : _envoyer,
                  style: IconButton.styleFrom(backgroundColor: CouleursCnx.primaire),
                  icon: _envoiEnCours
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Icon(
                          _enModification != null ? Icons.check_rounded : Icons.send_rounded,
                          color: Colors.white,
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Bulle extends StatelessWidget {
  const _Bulle({required this.message, required this.estMoi, this.surPiece, this.surAppuiLong});

  final MessageProjet message;
  final bool estMoi;
  final ValueChanged<PieceJointe>? surPiece;
  final VoidCallback? surAppuiLong;

  @override
  Widget build(BuildContext context) {
    final couleurTexte = estMoi ? Colors.white : CouleursCnx.texte;
    final contenu = message.supprime ? 'Message supprimé' : message.contenu;

    return Align(
      alignment: estMoi ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: surAppuiLong,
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
                Text(
                  message.nomAuteur,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: CouleursCnx.primaire,
                  ),
                ),
              if (contenu.isNotEmpty)
                Text(
                  contenu,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: couleurTexte,
                    fontStyle: message.supprime ? FontStyle.italic : null,
                  ),
                ),
              if (!message.supprime)
                for (final piece in message.piecesJointes)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: InkWell(
                      onTap: surPiece == null ? null : () => surPiece!(piece),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: estMoi ? const Color(0x33FFFFFF) : const Color(0xFFF1F2F4),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.insert_drive_file_outlined, size: 18, color: couleurTexte),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                piece.nom,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: couleurTexte,
                                ),
                              ),
                            ),
                            if (surPiece != null) ...[
                              const SizedBox(width: 6),
                              Icon(Icons.download_rounded, size: 16, color: couleurTexte),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
              const SizedBox(height: 2),
              Text(
                '${FormatCnx.date(message.date)} ${FormatCnx.heure(message.date)}${message.modifie ? ' · modifié' : ''}',
                style: TextStyle(
                  fontSize: 11,
                  color: estMoi ? const Color(0xFFD1FADF) : CouleursCnx.texteSecondaire,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
