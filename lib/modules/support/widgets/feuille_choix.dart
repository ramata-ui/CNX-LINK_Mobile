import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';

// Feuille de choix (maquette « 17c ») : titre, sous-titre, puis une carte par
// option avec un rond radio ; celle choisie est bordée de vert. Renvoie la
// valeur touchée, ou null si la feuille est fermée.
Future<T?> choisirDansFeuille<T>(
  BuildContext context, {
  required String titre,
  String? sousTitre,
  required List<({T valeur, String libelle})> options,
  T? valeur,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (contexte) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(contexte).height * 0.75),
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 30),
      children: [
        Text(titre, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
        if (sousTitre != null) ...[
          const SizedBox(height: 2),
          Text(sousTitre, style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire)),
        ],
        const SizedBox(height: 14),
        for (final option in options)
          _Option(
            libelle: option.libelle,
            choisie: option.valeur == valeur,
            surAppui: () => Navigator.of(contexte).pop(option.valeur),
          ),
      ],
    ),
  ),
);

class _Option extends StatelessWidget {
  const _Option({required this.libelle, required this.choisie, required this.surAppui});

  final String libelle;
  final bool choisie;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    const vert = Color(0xFF1D7852);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: choisie,
        button: true,
        child: Material(
          color: choisie ? const Color(0xFFF7FBF9) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: choisie ? const Color(0xFF8FD6B0) : const Color(0xFFE8ECEF)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: surAppui,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      libelle,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: choisie ? vert : const Color(0xFFC9CED6), width: 2),
                    ),
                    child: choisie
                        ? Container(
                            width: 11,
                            height: 11,
                            decoration: const BoxDecoration(color: vert, shape: BoxShape.circle),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
