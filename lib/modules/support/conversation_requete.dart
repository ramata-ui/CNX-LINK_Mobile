import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fichiers/classement_document.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_support.dart';
import 'modeles_support.dart';

// Éléments de la conversation d'une requête (maquette « 17 »), partagés par le
// détail et la messagerie : bulles sombres pour mes messages, blanches pour les
// autres, nom au-dessus et heure dessous, séparateur de jour, saisie en pilule.

const _fondMoi = Color(0xFF1F2A2E);

// « Aujourd'hui », « Hier » ou la date longue, au milieu du fil.
class SeparateurJour extends StatelessWidget {
  const SeparateurJour({super.key, required this.jour});

  final DateTime jour;

  static String libelle(DateTime jour, DateTime maintenant) {
    final aujourdhui = DateUtils.dateOnly(maintenant);
    final ecart = aujourdhui.difference(DateUtils.dateOnly(jour)).inDays;
    if (ecart == 0) return "Aujourd'hui";
    if (ecart == 1) return 'Hier';
    return FormatCnx.dateLongue(jour);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFE8EDEA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          libelle(jour, DateTime.now()),
          style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
        ),
      ),
    );
  }
}

// Saisie d'un commentaire (pilule blanche, trombone dedans, envoi rond vert à
// côté), avec une pièce jointe classée selon le droit.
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
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_fichier != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InputChip(
                  backgroundColor: Colors.white,
                  label: Text(_fichier!.libelle, overflow: TextOverflow.ellipsis),
                  avatar: const Icon(Icons.attach_file_rounded, size: 16),
                  onDeleted: _envoiEnCours ? null : () => setState(() => _fichier = null),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    padding: const EdgeInsets.only(left: 18, right: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: const [
                        BoxShadow(color: Color(0x0F111928), blurRadius: 10, offset: Offset(0, 2)),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _saisie,
                            minLines: 1,
                            maxLines: 5,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText: 'Écrire un message…',
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(vertical: 15),
                            ),
                          ),
                        ),
                        if (widget.peutJoindre)
                          IconButton(
                            tooltip: 'Joindre un fichier',
                            onPressed: _envoiEnCours ? null : _joindre,
                            icon: const Icon(
                              Icons.attach_file_rounded,
                              color: CouleursCnx.texteSecondaire,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Tooltip(
                  message: 'Envoyer',
                  child: Material(
                    color: CouleursCnx.primaire,
                    shape: const CircleBorder(),
                    elevation: 4,
                    shadowColor: const Color(0x4D1D7852),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _envoiEnCours ? null : _envoyer,
                      child: SizedBox.square(
                        dimension: 52,
                        child: Center(
                          child: _envoiEnCours
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, color: Colors.white, size: 22),
                        ),
                      ),
                    ),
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

// Une bulle du fil : le nom au-dessus (« Vous » pour mes messages) quand
// l'auteur change, la pièce jointe en carte, l'heure dessous.
class BulleCommentaire extends StatelessWidget {
  const BulleCommentaire({
    super.key,
    required this.commentaire,
    required this.estMoi,
    this.surPiece,
    this.avecAuteur = true,
  });

  final CommentaireRequete commentaire;
  final bool estMoi;
  final ValueChanged<PieceJointeRequete>? surPiece;
  final bool avecAuteur;

  @override
  Widget build(BuildContext context) {
    final piece = commentaire.pieceJointe;
    final date = commentaire.date;
    final largeurMax = MediaQuery.sizeOf(context).width * 0.78;
    final rayon = BorderRadius.only(
      topLeft: const Radius.circular(20),
      topRight: const Radius.circular(20),
      bottomLeft: Radius.circular(estMoi ? 20 : 6),
      bottomRight: Radius.circular(estMoi ? 6 : 20),
    );

    return Padding(
      padding: EdgeInsets.only(top: avecAuteur ? 8 : 3),
      child: Column(
        crossAxisAlignment: estMoi ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (avecAuteur)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
              child: Text(
                estMoi ? 'Vous' : commentaire.nomAuteur,
                style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
              ),
            ),
          if (commentaire.texte.isNotEmpty)
            Container(
              constraints: BoxConstraints(maxWidth: largeurMax),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: estMoi ? _fondMoi : Colors.white,
                borderRadius: rayon,
              ),
              child: Text(
                commentaire.texte,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: estMoi ? Colors.white : CouleursCnx.texte,
                ),
              ),
            ),
          if (piece != null)
            Padding(
              padding: EdgeInsets.only(top: commentaire.texte.isEmpty ? 0 : 4),
              child: _CartePiece(
                piece: piece,
                estMoi: estMoi,
                rayon: rayon,
                largeurMax: largeurMax,
                surAppui: surPiece == null ? null : () => surPiece!(piece),
              ),
            ),
          if (date != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 3, 4, 0),
              child: Text(
                FormatCnx.heure(date),
                style: const TextStyle(fontSize: 11.5, color: CouleursCnx.texteSecondaire),
              ),
            ),
        ],
      ),
    );
  }
}

// Pièce jointe en carte : carré d'icône, nom, et la flèche de téléchargement.
class _CartePiece extends StatelessWidget {
  const _CartePiece({
    required this.piece,
    required this.estMoi,
    required this.rayon,
    required this.largeurMax,
    required this.surAppui,
  });

  final PieceJointeRequete piece;
  final bool estMoi;
  final BorderRadius rayon;
  final double largeurMax;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    final couleur = estMoi ? Colors.white : CouleursCnx.texte;
    final nom = piece.nomAffiche;
    final extension = nom.contains('.') ? nom.split('.').last.toLowerCase() : '';
    final icone = switch (extension) {
      'jpg' || 'jpeg' || 'png' || 'webp' || 'gif' => Icons.image_outlined,
      'pdf' => Icons.picture_as_pdf_outlined,
      _ => Icons.insert_drive_file_outlined,
    };
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: largeurMax),
      child: Material(
        color: estMoi ? _fondMoi : Colors.white,
        borderRadius: rayon,
        child: InkWell(
          borderRadius: rayon,
          onTap: surAppui,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: estMoi ? const Color(0x24FFFFFF) : const Color(0xFFF4F6F5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icone, size: 20, color: couleur),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    nom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: couleur),
                  ),
                ),
                if (surAppui != null) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.download_rounded, size: 18, color: couleur),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
