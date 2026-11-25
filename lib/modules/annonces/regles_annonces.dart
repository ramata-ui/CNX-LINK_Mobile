import 'package:flutter/material.dart';

import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur.dart';
import 'modeles_annonces.dart';

// Règles des annonces côté client, reprises du site web
// (fonctionnalites/annonces : droits, réactions, commentaires, filtres).

class DroitsAnnonces {
  const DroitsAnnonces._(this._utilisateur);

  factory DroitsAnnonces.de(Utilisateur utilisateur) => DroitsAnnonces._(utilisateur);

  final Utilisateur _utilisateur;

  bool get voir => _utilisateur.peut('client.announcements');
  bool get ouvrir => _utilisateur.peut('client.announcements.detail');
  bool get telecharger => _utilisateur.peut('client.announcements.detail.download');
  bool get reagir => _utilisateur.peut('client.announcements.detail.react');
  bool get voirCommentaires => _utilisateur.peut('client.announcements.comments');
  bool get commenter => _utilisateur.peut('client.announcements.comments.write');
  bool get supprimerSesCommentaires =>
      _utilisateur.peut('client.announcements.comments.delete-own');
}

// Couleurs du badge de statut, comme le site web.
(Color, Color) couleursStatutAnnonce(String statut) => switch (statut.trim().toLowerCase()) {
  'publié' || 'published' => (const Color(0xFFF2F8F5), const Color(0xFF077A44)),
  'programmé' || 'scheduled' => (const Color(0xFFEEF2FF), const Color(0xFF3B4BB8)),
  'supprimé' || 'deleted' => (const Color(0xFFFDECEC), const Color(0xFFB53434)),
  _ => (const Color(0xFFF4F6F5), const Color(0xFF6B7280)),
};

// ----- Réactions -----

// Deux réactions seulement : « J'aime » et « Je n'aime pas ». Les anciens émojis
// restent comptés dans le bon camp.
enum SensReaction {
  aime('👍', "J'aime"),
  aimePas('👎', "Je n'aime pas");

  const SensReaction(this.emoji, this.libelle);

  final String emoji;
  final String libelle;
}

const _sensParEmoji = {
  '👍': SensReaction.aime,
  '❤️': SensReaction.aime,
  '😂': SensReaction.aime,
  '😮': SensReaction.aime,
  '👎': SensReaction.aimePas,
  '😢': SensReaction.aimePas,
  '😡': SensReaction.aimePas,
};

class ResumeReactions {
  const ResumeReactions({required this.compteurs, required this.mesEmojis, required this.monSens});

  final Map<SensReaction, int> compteurs;

  // Émojis posés par l'utilisateur connecté, à retirer avant d'en poser un autre.
  final List<String> mesEmojis;
  final SensReaction? monSens;
}

ResumeReactions resumerReactions(List<Reaction> reactions, int idUtilisateur) {
  final compteurs = {for (final sens in SensReaction.values) sens: 0};
  final mesEmojis = <String>[];
  for (final reaction in reactions) {
    final sens = _sensParEmoji[reaction.emoji];
    if (sens != null) compteurs[sens] = compteurs[sens]! + 1;
    if (reaction.idUtilisateur == idUtilisateur) mesEmojis.add(reaction.emoji);
  }
  return ResumeReactions(
    compteurs: compteurs,
    mesEmojis: mesEmojis,
    monSens: mesEmojis.isEmpty ? null : _sensParEmoji[mesEmojis.first],
  );
}

// ----- Commentaires -----

class NoeudCommentaire {
  NoeudCommentaire(this.commentaire);

  final CommentaireAnnonce commentaire;
  final List<NoeudCommentaire> reponses = [];
}

// Arbre des commentaires, du plus ancien au plus récent ; une réponse dont le
// parent est inconnu devient un commentaire racine plutôt que d'être perdue.
List<NoeudCommentaire> construireArbre(List<CommentaireAnnonce> liste) {
  final parId = {for (final c in liste) c.id: NoeudCommentaire(c)};
  final racines = <NoeudCommentaire>[];
  for (final noeud in parId.values) {
    final parent = noeud.commentaire.idParent == null ? null : parId[noeud.commentaire.idParent];
    (parent?.reponses ?? racines).add(noeud);
  }
  void trier(List<NoeudCommentaire> noeuds) {
    noeuds.sort(
      (a, b) =>
          (a.commentaire.creeLe ?? DateTime(0)).compareTo(b.commentaire.creeLe ?? DateTime(0)),
    );
    for (final noeud in noeuds) {
      trier(noeud.reponses);
    }
  }

  trier(racines);
  return racines;
}

// Une mention est stockée « @[Nom Complet](id) » : on affiche « @Nom Complet ».
final _jetonMention = RegExp(r'@\[([^\]]+)\]\((\d+)\)');

List<({String texte, bool mention})> analyserContenu(String contenu) {
  final segments = <({String texte, bool mention})>[];
  var position = 0;
  for (final trouve in _jetonMention.allMatches(contenu)) {
    if (trouve.start > position) {
      segments.add((texte: contenu.substring(position, trouve.start), mention: false));
    }
    segments.add((texte: '@${trouve.group(1)}', mention: true));
    position = trouve.end;
  }
  if (position < contenu.length) segments.add((texte: contenu.substring(position), mention: false));
  return segments;
}

// ----- Filtres du fil -----

// Plus récentes d'abord ; sans date de création, à la fin.
List<Annonce> trierParDate(List<Annonce> annonces) => [...annonces]
  ..sort((a, b) {
    if (a.creeLe == null && b.creeLe == null) return 0;
    if (a.creeLe == null) return 1;
    if (b.creeLe == null) return -1;
    return b.creeLe!.compareTo(a.creeLe!);
  });

DateTimeRange moisEnCours(DateTime maintenant) => DateTimeRange(
  start: DateTime(maintenant.year, maintenant.month),
  end: DateTime(maintenant.year, maintenant.month + 1, 0),
);

// Bornes incluses, du début du premier jour à la fin du dernier.
bool estDansPeriode(Annonce annonce, DateTimeRange periode) {
  final date = annonce.creeLe;
  if (date == null) return false;
  final fin = DateTime(periode.end.year, periode.end.month, periode.end.day, 23, 59, 59);
  return !date.isBefore(DateUtils.dateOnly(periode.start)) && !date.isAfter(fin);
}
