import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/session/utilisateur.dart';
import '../../noyau/theme/couleurs.dart';
import 'avatar_initiales.dart';
import 'carte_requete.dart';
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final requete in triees)
          InkWell(
            onTap: () => surAppui(requete),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: _LigneConversation(
                requete: requete,
                nom: interlocuteurRequete(requete, moi),
                idPhoto: idPhotoInterlocuteur(requete, moi),
                date: dateListeRequete(_activite(requete)),
              ),
            ),
          ),
      ],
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
    final objet = [
      requete.sujet.isEmpty ? 'Sans objet' : requete.sujet,
      ?requete.nomProjet,
    ].join(' · ');
    final photo = idPhoto == null ? null : ref.watch(photoCompteProvider(idPhoto!)).value;

    return Row(
      children: [
        AvatarInitiales(nom: nom, photo: photo),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      nom,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: CouleursCnx.texte,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    date,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: nonLu ? FontWeight.w700 : FontWeight.w400,
                      color: nonLu ? CouleursCnx.primaireVif : const Color(0xFF8D97A5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      objet,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: nonLu ? FontWeight.w600 : FontWeight.w400,
                        color: nonLu ? CouleursCnx.texte : CouleursCnx.texteSecondaire,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (nonLu)
                    _NonLusVert(nombre: requete.nonLus)
                  else
                    PastilleStatutRequete(statut: requete.statut),
                ],
              ),
            ],
          ),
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
