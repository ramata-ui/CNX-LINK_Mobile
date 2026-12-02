import 'package:flutter/material.dart';

import '../../../composants/linky.dart';
import '../../../noyau/theme/couleurs.dart';

// En-tête du chat (maquettes « 23 » et « 24 ») : boutons ronds blancs sur le
// fond dégradé. Retour à gauche (la conversation est gardée), « Linky » au
// centre, puis nouvelle conversation et fermer (la conversation est terminée,
// comme « Fermer » sur le site).
class EnteteLinky extends StatelessWidget {
  const EnteteLinky({
    super.key,
    required this.enConversation,
    required this.surNouvelle,
    required this.surFermer,
    required this.surTerminer,
  });

  final bool enConversation;
  final VoidCallback? surNouvelle;
  final VoidCallback surFermer;
  final VoidCallback surTerminer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: Row(
        children: [
          _BoutonBlanc(icone: Icons.arrow_back_rounded, libelle: 'Retour', surAppui: surFermer),
          const SizedBox(width: 52),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (enConversation) ...[
                  const ImageLinky(ExpressionLinky.tete, taille: 30),
                  const SizedBox(width: 6),
                ],
                Text(
                  'Linky',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: enConversation ? CouleursCnx.texte : CouleursCnx.primaire,
                  ),
                ),
              ],
            ),
          ),
          _BoutonBlanc(
            icone: Icons.edit_outlined,
            libelle: 'Nouvelle conversation',
            surAppui: surNouvelle,
          ),
          const SizedBox(width: 8),
          _BoutonBlanc(
            icone: Icons.close_rounded,
            libelle: 'Fermer la conversation',
            surAppui: surTerminer,
          ),
        ],
      ),
    );
  }
}

class _BoutonBlanc extends StatelessWidget {
  const _BoutonBlanc({required this.icone, required this.libelle, required this.surAppui});

  final IconData icone;
  final String libelle;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: libelle,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: surAppui,
          child: SizedBox.square(
            dimension: 44,
            child: Icon(
              icone,
              size: 21,
              color: surAppui == null ? const Color(0xFFB0B6C0) : CouleursCnx.texte,
            ),
          ),
        ),
      ),
    );
  }
}
