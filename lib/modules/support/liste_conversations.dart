import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/session/utilisateur.dart';
import '../../noyau/theme/couleurs.dart';
import 'avatar_initiales.dart';
import 'depot_support.dart';
import 'modeles_support.dart';
import 'regles_support.dart';

// Messagerie comme sur le site web (modèle WhatsApp) : lignes libres, sans cadre ni trait,
// les plus récentes en haut. Avatar et nom de l'interlocuteur, date à droite ;
// objet et projet dessous, avec le statut ou le nombre de messages non lus.
class ListeConversations extends StatelessWidget {
  const ListeConversations({
    super.key,
    required this.requetes,
    required this.moi,
    required this.surAppui,
  });

  final List<RequeteSupport> requetes;
  final Utilisateur moi;
  final ValueChanged<RequeteSupport> surAppui;

  static DateTime _activite(RequeteSupport r) =>
      r.majLe ?? r.creeLe ?? DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Widget build(BuildContext context) {
    final triees = [...requetes]..sort((a, b) => _activite(b).compareTo(_activite(a)));
    // Maquette « 16 » : un bloc blanc d'un bord à l'autre, une ligne fine entre
    // les requêtes, fond vert très pâle sur celles qui ont des non-lus.
    return Material(
      color: CouleursCnx.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, requete) in triees.indexed) ...[
            if (index > 0) const Divider(height: 1, color: Color(0xFFEEF0F3)),
            Ink(
              color: requete.nonLus > 0 ? const Color(0xFFF7FBF9) : CouleursCnx.surface,
              child: InkWell(
                onTap: () => surAppui(requete),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: _LigneConversation(
                    requete: requete,
                    nom: interlocuteurRequete(requete, moi),
                    idPhoto: idPhotoInterlocuteur(requete, moi),
                    date: dateListeRequete(_activite(requete)),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LigneConversation extends ConsumerWidget {
  const _LigneConversation({
    required this.requete,
    required this.nom,
    required this.idPhoto,
    required this.date,
  });

  final RequeteSupport requete;
  final String nom;

  // Compte dont on affiche la photo ; null pour une équipe masquée ou sans compte.
  final int? idPhoto;
  final String date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nonLu = requete.nonLus > 0;
    final photo = idPhoto == null ? null : ref.watch(photoCompteProvider(idPhoto!)).value;
    final (_, couleurStatut) = couleursStatut(requete.statut);

    // Objet en titre, puis l'interlocuteur et le statut (en couleur), et le
    // projet s'il y en a un ; l'heure et les non-lus à droite.
    return Row(
      children: [
        AvatarInitiales(nom: nom, photo: photo, taille: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                requete.sujet.isEmpty ? 'Sans objet' : requete.sujet,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: nonLu ? FontWeight.w700 : FontWeight.w500,
                  color: CouleursCnx.texte,
                ),
              ),
              const SizedBox(height: 3),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '$nom · '),
                    TextSpan(
                      text: libelleStatut(requete.statut),
                      style: TextStyle(color: couleurStatut, fontWeight: FontWeight.w600),
                    ),
                    if (requete.nomProjet != null) TextSpan(text: ' · ${requete.nomProjet}'),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  color: nonLu ? const Color(0xFF3B4256) : CouleursCnx.texteSecondaire,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              date,
              style: TextStyle(
                fontSize: 12,
                fontWeight: nonLu ? FontWeight.w600 : FontWeight.w400,
                color: nonLu ? CouleursCnx.primaire : CouleursCnx.texteSecondaire,
              ),
            ),
            const SizedBox(height: 6),
            if (nonLu) _NonLusVert(nombre: requete.nonLus) else const SizedBox(height: 22),
          ],
        ),
      ],
    );
  }
}

// Rond vert du nombre de messages non lus, comme le site web.
class _NonLusVert extends StatelessWidget {
  const _NonLusVert({required this.nombre});

  final int nombre;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$nombre message${nombre > 1 ? 's' : ''} non lu${nombre > 1 ? 's' : ''}',
      child: Container(
        constraints: const BoxConstraints(minWidth: 20),
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: CouleursCnx.primaireVif,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          nombre > 99 ? '99+' : '$nombre',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
    );
  }
}
