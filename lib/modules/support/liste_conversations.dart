import 'package:flutter/material.dart';

import '../../noyau/theme/couleurs.dart';
import 'carte_requete.dart';
import 'modeles_support.dart';
import 'regles_support.dart';

// « Messagerie » ou « Liste », comme les boutons de vue du site web.
class BasculeVueRequetes extends StatelessWidget {
  const BasculeVueRequetes({super.key, required this.messagerie, required this.surChoix});

  final bool messagerie;
  final ValueChanged<bool> surChoix;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<bool>(
      segments: const [
        ButtonSegment(
          value: true,
          icon: Icon(Icons.forum_outlined, size: 18),
          label: Text('Messagerie'),
        ),
        ButtonSegment(
          value: false,
          icon: Icon(Icons.view_agenda_outlined, size: 18),
          label: Text('Liste'),
        ),
      ],
      selected: {messagerie},
      showSelectedIcon: false,
      onSelectionChanged: (choix) => surChoix(choix.first),
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: CouleursCnx.primaireClair,
        selectedForegroundColor: CouleursCnx.primaire,
        backgroundColor: CouleursCnx.surface,
        side: const BorderSide(color: CouleursCnx.bordure),
        // Police du thème (Inter) : sans elle, les libellés passaient en police système.
        textStyle: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// Liste des conversations de la messagerie : numéro, statut, objet, projet,
// ouverture ou clôture, et nombre de messages non lus.
class ListeConversations extends StatelessWidget {
  const ListeConversations({super.key, required this.requetes, required this.surAppui});

  final List<RequeteSupport> requetes;
  final ValueChanged<RequeteSupport> surAppui;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEFF2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (index, requete) in requetes.indexed)
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => surAppui(requete),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    border: index == 0
                        ? null
                        : const Border(top: BorderSide(color: Color(0xFFF1F2F4))),
                  ),
                  child: _LigneConversation(requete: requete),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LigneConversation extends StatelessWidget {
  const _LigneConversation({required this.requete});

  final RequeteSupport requete;

  @override
  Widget build(BuildContext context) {
    final nonLu = requete.nonLus > 0;

    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: CouleursCnx.primaireClair,
          child: Icon(
            nonLu ? Icons.mark_chat_unread_outlined : Icons.chat_bubble_outline_rounded,
            size: 20,
            color: CouleursCnx.primaire,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      requete.numero.isEmpty ? '#${requete.id}' : requete.numero,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: CouleursCnx.primaire,
                      ),
                    ),
                  ),
                  PastilleStatutRequete(statut: requete.statut),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                requete.sujet.isEmpty ? 'Sans objet' : requete.sujet,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: nonLu ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                [
                  if (requete.nomProjet != null) 'Projet ${requete.nomProjet}',
                  sousTitreRequete(requete),
                ].where((texte) => texte.isNotEmpty).join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
              ),
            ],
          ),
        ),
        if (nonLu) ...[
          const SizedBox(width: 8),
          Container(
            constraints: const BoxConstraints(minWidth: 20),
            height: 20,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: CouleursCnx.pastille,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              requete.nonLus > 99 ? '99+' : '${requete.nonLus}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
