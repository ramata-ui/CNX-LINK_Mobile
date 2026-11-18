import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fichiers/classement_document.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_support.dart';
import 'modeles_support.dart';

// Éléments de la conversation d'une requête, partagés par le détail et la messagerie.

// Saisie d'un commentaire, avec une pièce jointe classée selon le droit.
class ZoneSaisieRequete extends ConsumerStatefulWidget {
  const ZoneSaisieRequete({super.key, required this.idRequete, required this.peutJoindre});

  final int idRequete;
  final bool peutJoindre;

  @override
  ConsumerState<ZoneSaisieRequete> createState() => _ZoneSaisieRequeteState();
}

class _ZoneSaisieRequeteState extends ConsumerState<ZoneSaisieRequete> {
  final _saisie = TextEditingController();
  FichierClasse? _fichier;
  bool _envoiEnCours = false;

  @override
  void dispose() {
    _saisie.dispose();
    super.dispose();
  }

  Future<void> _joindre() async {
    final fichier = await choisirFichierClasse(context, ref, module: 'support');
    if (fichier != null && mounted) setState(() => _fichier = fichier);
  }

  Future<void> _envoyer() async {
    if (_envoiEnCours || (_saisie.text.trim().isEmpty && _fichier == null)) return;
    setState(() => _envoiEnCours = true);
    final resultat = await ref
        .read(depotSupportProvider)
        .envoyerCommentaire(widget.idRequete, _saisie.text, fichier: _fichier);
    if (!mounted) return;
    setState(() => _envoiEnCours = false);
    switch (resultat) {
      case Succes():
        _saisie.clear();
        setState(() => _fichier = null);
        ref.invalidate(commentairesRequeteProvider(widget.idRequete));
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_fichier != null)
              InputChip(
                label: Text(_fichier!.libelle, overflow: TextOverflow.ellipsis),
                avatar: const Icon(Icons.attach_file_rounded, size: 16),
                onDeleted: _envoiEnCours ? null : () => setState(() => _fichier = null),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (widget.peutJoindre)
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
                  tooltip: 'Envoyer',
                  onPressed: _envoiEnCours ? null : _envoyer,
                  style: IconButton.styleFrom(backgroundColor: CouleursCnx.primaire),
                  icon: _envoiEnCours
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class BulleCommentaire extends StatelessWidget {
  const BulleCommentaire({
    super.key,
    required this.commentaire,
    required this.estMoi,
    this.surPiece,
  });

  final CommentaireRequete commentaire;
  final bool estMoi;
  final ValueChanged<PieceJointeRequete>? surPiece;

  @override
  Widget build(BuildContext context) {
    final couleurTexte = estMoi ? Colors.white : CouleursCnx.texte;
    final piece = commentaire.pieceJointe;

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
              Text(
                commentaire.nomAuteur,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: CouleursCnx.primaire,
                ),
              ),
            if (commentaire.texte.isNotEmpty)
              Text(
                commentaire.texte,
                style: TextStyle(fontSize: 14, height: 1.35, color: couleurTexte),
              ),
            if (piece != null)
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
                            piece.nomAffiche,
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
            if (commentaire.date != null) ...[
              const SizedBox(height: 2),
              Text(
                '${FormatCnx.date(commentaire.date)} ${FormatCnx.heure(commentaire.date!)}',
                style: TextStyle(
                  fontSize: 11,
                  color: estMoi ? const Color(0xFFD1FADF) : CouleursCnx.texteSecondaire,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
