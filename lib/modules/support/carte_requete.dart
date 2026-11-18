import 'package:flutter/material.dart';

import '../../composants/pastille_statut.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/theme/couleurs.dart';
import 'modeles_support.dart';
import 'regles_support.dart';

// Badges de statut et de priorité, aux couleurs du site web.
class PastilleStatutRequete extends StatelessWidget {
  const PastilleStatutRequete({super.key, required this.statut});

  final String statut;

  @override
  Widget build(BuildContext context) {
    final (fond, texte) = couleursStatut(statut);
    return PastilleStatut(libelle: libelleStatut(statut), fond: fond, texte: texte);
  }
}

class PastillePriorite extends StatelessWidget {
  const PastillePriorite({super.key, required this.libelle});

  final String libelle;

  @override
  Widget build(BuildContext context) {
    final (fond, texte) = couleursPriorite(libelle);
    return PastilleStatut(libelle: libelle, fond: fond, texte: texte);
  }
}

// Carte d'une requête dans la liste : numéro, statut, objet, type, priorité,
// auteur pour une requête reçue, date et messages non lus.
class CarteRequete extends StatelessWidget {
  const CarteRequete({
    super.key,
    required this.requete,
    required this.afficherAuteur,
    this.surAppui,
  });

  final RequeteSupport requete;
  final bool afficherAuteur;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    final priorite = requete.libellePriorite ?? requete.priorite;

    return Material(
      color: CouleursCnx.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: surAppui,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEDEFF2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      requete.numero.isEmpty ? '—' : requete.numero,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: CouleursCnx.primaire,
                      ),
                    ),
                  ),
                  if (requete.nonLus > 0) ...[
                    _CompteurNonLus(nombre: requete.nonLus),
                    const SizedBox(width: 8),
                  ],
                  PastilleStatutRequete(statut: requete.statut),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                requete.sujet.isEmpty ? 'Sans objet' : requete.sujet,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              if (requete.type != null || priorite != null) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (requete.type != null) _Etiquette(requete.type!),
                    if (priorite != null) PastillePriorite(libelle: priorite),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Text(
                [
                  if (afficherAuteur) requete.auteur.nom,
                  ?requete.nomProjet,
                  if (requete.creeLe != null) FormatCnx.date(requete.creeLe),
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Etiquette extends StatelessWidget {
  const _Etiquette(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CouleursCnx.bordure),
      ),
      child: Text(
        texte,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: CouleursCnx.texteCorps,
        ),
      ),
    );
  }
}

class _CompteurNonLus extends StatelessWidget {
  const _CompteurNonLus({required this.nombre});

  final int nombre;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '$nombre message${nombre > 1 ? 's' : ''} non lu${nombre > 1 ? 's' : ''}',
      child: Container(
        constraints: const BoxConstraints(minWidth: 20),
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: CouleursCnx.pastille,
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
