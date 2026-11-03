import 'dart:convert';

// Passage du HTML de l'API (éditeur de texte riche du site web) au texte simple,
// et inversement. Partagé par le pipeline et le support.

// Retire les balises HTML et décode les entités courantes.
String texteSansHtml(String html) {
  final avecSauts = html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p>\s*<p[^>]*>', caseSensitive: false), '\n');
  return avecSauts
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .trim();
}

// Texte saisi dans l'application vers le HTML attendu par le site web : un paragraphe par ligne.
String texteVersHtml(String texte) {
  const echappement = HtmlEscape(HtmlEscapeMode.element);
  return texte.trim().split('\n').map((ligne) => '<p>${echappement.convert(ligne)}</p>').join();
}
