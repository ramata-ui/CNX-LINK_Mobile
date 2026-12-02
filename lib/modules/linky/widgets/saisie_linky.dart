import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../modeles_linky.dart';

// Zone de saisie (maquettes « 23 » et « 24 ») : une carte blanche arrondie et
// ombrée, posée en bas, avec la question et le bouton rond d'envoi en dégradé
// vert. Texte seulement : l'API de Linky ne reçoit que du texte.
class SaisieLinky extends StatelessWidget {
  const SaisieLinky({
    super.key,
    required this.controleur,
    required this.enAttente,
    required this.surEnvoi,
  });

  final TextEditingController controleur;
  final bool enAttente;
  final VoidCallback surEnvoi;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 6, 8, 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                boxShadow: const [
                  BoxShadow(color: Color(0x14111928), blurRadius: 30, offset: Offset(0, 10)),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: controleur,
                      enabled: !enAttente,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: longueurMaxMessage,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => surEnvoi(),
                      decoration: const InputDecoration(
                        hintText: 'Posez votre question à Linky',
                        counterText: '',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder(
                    valueListenable: controleur,
                    builder: (context, valeur, _) => _BoutonEnvoi(
                      surAppui: !enAttente && valeur.text.trim().isNotEmpty ? surEnvoi : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ne saisissez pas de données personnelles ou confidentielles.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: CouleursCnx.texteSecondaire),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoutonEnvoi extends StatelessWidget {
  const _BoutonEnvoi({required this.surAppui});

  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    final actif = surAppui != null;
    return Tooltip(
      message: 'Envoyer',
      child: Material(
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: actif
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF3FA372), Color(0xFF024534)],
                  )
                : null,
            color: actif ? null : const Color(0xFFD1D5DB),
          ),
          child: InkWell(
            onTap: surAppui,
            child: const SizedBox.square(
              dimension: 46,
              child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ),
      ),
    );
  }
}
