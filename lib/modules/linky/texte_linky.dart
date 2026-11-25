import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../noyau/theme/couleurs.dart';
import 'regles_linky.dart';

// Réponse de Linky, écrite en Markdown comme tout modèle de langue : titres,
// listes, gras, italique, code et liens sont mis en forme, jamais laissés avec
// leurs `**` ou `[ ]( )`. Un lien sans texte affiche le nom de l'écran.
class TexteLinky extends StatefulWidget {
  const TexteLinky(this.texte, {super.key, required this.surLien, this.style});

  final String texte;
  final ValueChanged<String> surLien;
  final TextStyle? style;

  @override
  State<TexteLinky> createState() => _TexteLinkyState();
}

class _TexteLinkyState extends State<TexteLinky> {
  final _reconnaisseurs = <TapGestureRecognizer>[];

  static final _enLigne = RegExp(
    r'\[([^\]]+)\]\(([^)\s]+)\)' // [texte](adresse)
    r'|<(https?://[^>\s]+)>' // <adresse>
    r'|(https?://[^\s)]+[^\s).,;:!?])' // adresse brute
    r'|\*\*(.+?)\*\*|__(.+?)__' // gras
    r'|\*([^*\s][^*]*?)\*|_([^_\s][^_]*?)_' // italique
    r'|`([^`]+)`', // code
  );

  @override
  void dispose() {
    _viderReconnaisseurs();
    super.dispose();
  }

  void _viderReconnaisseurs() {
    for (final r in _reconnaisseurs) {
      r.dispose();
    }
    _reconnaisseurs.clear();
  }

  List<InlineSpan> _segments(String ligne, TextStyle base) {
    final segments = <InlineSpan>[];
    var position = 0;
    for (final m in _enLigne.allMatches(ligne)) {
      if (m.start > position) segments.add(TextSpan(text: ligne.substring(position, m.start)));
      final adresse = m.group(2) ?? m.group(3) ?? m.group(4);
      if (adresse != null) {
        final texte = m.group(1);
        final libelle = texte == null || texte == adresse || texte.startsWith('http')
            ? nomLien(adresse)
            : texte;
        final reconnaisseur = TapGestureRecognizer()..onTap = () => widget.surLien(adresse);
        _reconnaisseurs.add(reconnaisseur);
        segments.add(
          TextSpan(
            text: libelle,
            recognizer: reconnaisseur,
            style: const TextStyle(
              color: CouleursCnx.primaire,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
            ),
          ),
        );
      } else if (m.group(5) != null || m.group(6) != null) {
        segments.add(
          TextSpan(
            children: _segments(m.group(5) ?? m.group(6)!, base),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      } else if (m.group(7) != null || m.group(8) != null) {
        segments.add(
          TextSpan(
            children: _segments(m.group(7) ?? m.group(8)!, base),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      } else {
        segments.add(
          TextSpan(
            text: m.group(9),
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: (base.fontSize ?? 14) - 1,
              backgroundColor: const Color(0x14111928),
            ),
          ),
        );
      }
      position = m.end;
    }
    if (position < ligne.length) segments.add(TextSpan(text: ligne.substring(position)));
    return segments;
  }

  @override
  Widget build(BuildContext context) {
    _viderReconnaisseurs();
    final base = widget.style ?? DefaultTextStyle.of(context).style;
    final blocs = <Widget>[];
    var paragraphe = <String>[];

    void fermerParagraphe() {
      if (paragraphe.isEmpty) return;
      blocs.add(Text.rich(TextSpan(children: _segments(paragraphe.join('\n'), base)), style: base));
      paragraphe = [];
    }

    for (final brute in widget.texte.replaceAll('\r', '').split('\n')) {
      final ligne = brute.trimRight();
      final titre = RegExp(r'^#{1,6}\s+(.*)$').firstMatch(ligne);
      final puce = RegExp(r'^\s*[-*+•]\s+(.*)$').firstMatch(ligne);
      final numero = RegExp(r'^\s*(\d+)[.)]\s+(.*)$').firstMatch(ligne);
      if (ligne.trim().isEmpty) {
        fermerParagraphe();
      } else if (titre != null) {
        fermerParagraphe();
        blocs.add(
          Text.rich(
            TextSpan(children: _segments(titre.group(1)!, base)),
            style: base.copyWith(fontWeight: FontWeight.w800, fontSize: (base.fontSize ?? 14) + 1),
          ),
        );
      } else if (puce != null || numero != null) {
        fermerParagraphe();
        blocs.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 20,
                child: Text(
                  puce != null ? '•' : '${numero!.group(1)}.',
                  style: base.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(children: _segments(puce?.group(1) ?? numero!.group(2)!, base)),
                  style: base,
                ),
              ),
            ],
          ),
        );
      } else {
        paragraphe.add(ligne);
      }
    }
    fermerParagraphe();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, bloc) in blocs.indexed) ...[
          if (index > 0) const SizedBox(height: 6),
          bloc,
        ],
      ],
    );
  }
}
