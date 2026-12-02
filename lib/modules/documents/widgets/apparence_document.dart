import 'package:flutter/material.dart';

import '../modeles_documents.dart';

// Couleur et sigle d'un document selon son extension (PDF rouge, Word bleu…).
({Color couleur, Color fond, String sigle}) apparenceDocument(DocumentEspace document) =>
    apparenceExtension(document.extensionFichier);

({Color couleur, Color fond, String sigle}) apparenceExtension(String extension) {
  final sigle = extension.isEmpty ? 'DOC' : extension.toUpperCase();
  final couleur = switch (extension) {
    'pdf' => const Color(0xFFB42318),
    'doc' || 'docx' => const Color(0xFF2B5BD7),
    'xls' || 'xlsx' || 'csv' => const Color(0xFF0F7B45),
    'ppt' || 'pptx' => const Color(0xFFB4531F),
    'jpg' || 'jpeg' || 'png' || 'gif' || 'webp' => const Color(0xFF6D4BC4),
    'mp4' || 'mov' || 'webm' => const Color(0xFF0E7490),
    _ => const Color(0xFF3D4E78),
  };
  return (couleur: couleur, fond: couleur.withValues(alpha: 0.1), sigle: sigle);
}

// « 2,4 Mo », « 640 Ko ».
String tailleDocument(int octets) {
  if (octets < 1024) return '$octets o';
  if (octets < 1024 * 1024) return '${(octets / 1024).round()} Ko';
  return '${(octets / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} Mo';
}

// Pastille carrée avec le sigle du type, pour les listes.
class SigleDocument extends StatelessWidget {
  SigleDocument({super.key, required DocumentEspace document, this.taille = 44})
    : extension = document.extensionFichier;

  const SigleDocument.extension({super.key, required this.extension, this.taille = 44});

  final String extension;
  final double taille;

  @override
  Widget build(BuildContext context) {
    final apparence = apparenceExtension(extension);
    return Container(
      width: taille,
      height: taille,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: apparence.fond,
        borderRadius: BorderRadius.circular(taille * 0.27),
      ),
      child: Text(
        apparence.sigle.length > 4 ? apparence.sigle.substring(0, 4) : apparence.sigle,
        style: TextStyle(
          fontSize: taille * 0.25,
          fontWeight: FontWeight.w800,
          color: apparence.couleur,
        ),
      ),
    );
  }
}

// Vignette de la grille : une feuille blanche posée sur un fond clair, avec
// l'étiquette du type en bas.
class VignetteDocument extends StatelessWidget {
  const VignetteDocument({super.key, required this.document});

  final DocumentEspace document;

  @override
  Widget build(BuildContext context) {
    final apparence = apparenceDocument(document);
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8EDEA)),
      ),
      child: Container(
        width: 44,
        height: 54,
        alignment: Alignment.bottomCenter,
        padding: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          boxShadow: const [
            BoxShadow(color: Color(0x14111928), blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: apparence.couleur,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            apparence.sigle.length > 4 ? apparence.sigle.substring(0, 4) : apparence.sigle,
            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}
