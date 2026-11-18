import 'package:flutter/material.dart';

// Petite étiquette arrondie de statut (« En attente », « Réalisation »…).
class PastilleStatut extends StatelessWidget {
  const PastilleStatut({super.key, required this.libelle, required this.fond, required this.texte});

  final String libelle;
  final Color fond;
  final Color texte;

  // Couleurs des statuts de requête, comme sur les maquettes.
  factory PastilleStatut.requete(String cleStatut, String libelle) {
    final (fond, texte) = switch (cleStatut) {
      'pending' => (const Color(0xFFFEF0E6), const Color(0xFFB54708)),
      'treated' || 'cancelled' => (const Color(0xFFF1F2F4), const Color(0xFF4B5563)),
      'rejected' => (const Color(0xFFFEF3F2), const Color(0xFFB42318)),
      'in_progress' => (const Color(0xFFE8EDFB), const Color(0xFF3949AB)),
      _ => (const Color(0xFFEEF8F3), const Color(0xFF077A44)),
    };
    return PastilleStatut(libelle: libelle, fond: fond, texte: texte);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(12)),
      child: Text(
        libelle,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: texte),
      ),
    );
  }
}
