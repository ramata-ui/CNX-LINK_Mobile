import 'package:flutter/material.dart';

// Intertitre de période (« Aujourd'hui », « Hier »…) sur une bande gris clair.
class IntertitrePeriode extends StatelessWidget {
  const IntertitrePeriode(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFF6F7F9),
      padding: const EdgeInsets.fromLTRB(16, 7, 16, 7),
      child: Text(
        texte,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF8D97A5)),
      ),
    );
  }
}
