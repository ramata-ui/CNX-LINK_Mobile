import 'package:flutter/material.dart';

import '../../noyau/format/format_cnx.dart';
import 'modeles_pipeline.dart';

// Règles d'affichage du pipeline, reprises du site web (fonctionnalites/projets/utilitaires).

enum EtapePipeline {
  opportunite('Opportunité', 'client.pipeline.opportunities'),
  offre('Offre', 'client.pipeline.offers'),
  projet('Projet', 'client.pipeline.projects');

  const EtapePipeline(this.libelle, this.privilege);

  final String libelle;

  // Privilège qui ouvre cette étape côté client.
  final String privilege;

  String get pluriel => '${libelle}s';

  // « Aucune opportunité », « Aucune offre », « Aucun projet ».
  String get aucun => this == projet ? 'Aucun projet' : 'Aucune ${libelle.toLowerCase()}';

  // Accord de « assigné » avec l'étape (projet au masculin, les autres au féminin).
  String get accordAssigne => this == projet ? 'assigné' : 'assignée';
}

// Recherche locale, comme le site : nom de l'affaire, client, catégorie ou membre.
bool correspondRecherche(AffairePipeline affaire, String recherche) {
  final cherche = recherche.trim().toLowerCase();
  if (cherche.isEmpty) return true;
  return [
    affaire.nom,
    ?affaire.client,
    ?affaire.categorie,
    for (final membre in affaire.membres) membre.nom,
  ].any((texte) => texte.toLowerCase().contains(cherche));
}

// Étape d'une affaire d'après son statut : opportunité, offre (en évaluation), sinon projet.
EtapePipeline etapeDe(AffairePipeline affaire) {
  switch (affaire.etapeServeur) {
    case 'Opportunité':
      return EtapePipeline.opportunite;
    case 'Offre':
      return EtapePipeline.offre;
    case 'Projet':
      return EtapePipeline.projet;
  }
  if (affaire.statut == 'opportunite') return EtapePipeline.opportunite;
  if (affaire.statut == 'evaluation') return EtapePipeline.offre;
  return EtapePipeline.projet;
}

// Tous les statuts, à passer à GET /projects : sans ce filtre, le serveur ne renvoie que les projets.
const statutsPipeline = 'opportunite,evaluation,initialisation,realisation,cloture,rex';

const _libellesStatut = {
  'opportunite': 'Opportunité',
  'evaluation': 'Évaluation',
  'initialisation': 'Initialisation',
  'realisation': 'Réalisation',
  'cloture': 'Clôture',
  'rex': 'Rex',
};

String libelleStatut(String statut) => _libellesStatut[statut] ?? statut;

({Color fond, Color texte}) couleursStatut(String statut) => switch (statut) {
  'realisation' => (fond: const Color(0xFFF2F8F5), texte: const Color(0xFF077A44)),
  'opportunite' ||
  'evaluation' ||
  'initialisation' => (fond: const Color(0xFFEEF2FF), texte: const Color(0xFF3B4BB8)),
  _ => (fond: const Color(0xFFF4F6F5), texte: const Color(0xFF6B7280)),
};

Color couleurPriorite(String? priorite) => switch (priorite) {
  'Critique' => const Color(0xFFB53434),
  'Haute' || 'Moyenne' => const Color(0xFFB4531F),
  'Faible' => const Color(0xFF6B7280),
  _ => const Color(0xFF3B4BB8),
};

// Phases de projet proposées dans le filtre de l'onglet Projet.
const filtresPhase = [
  (cle: 'initialisation', libelle: 'Initialisation'),
  (cle: 'realisation', libelle: 'Réalisation'),
  (cle: 'cloture', libelle: 'Clôturé'),
  (cle: 'rex', libelle: 'REX'),
];

// Montant lisible en FCFA : milliers en K, millions en M (150 K FCFA, 5,8 M FCFA).
String montant(Object? valeur) {
  if (valeur == null || '$valeur'.trim().isEmpty) return '—';
  final nombre = valeur is num
      ? valeur.toDouble()
      : double.tryParse('$valeur'.replaceAll(RegExp(r'[^\d.-]'), ''));
  if (nombre == null || nombre == 0) return '$valeur';
  if (nombre >= 1000000) {
    final millions = nombre / 1000000;
    final texte = millions == millions.roundToDouble()
        ? '${millions.round()}'
        : millions.toStringAsFixed(1).replaceAll('.', ',');
    return '$texte M FCFA';
  }
  if (nombre >= 1000) return '${(nombre / 1000).round()} K FCFA';
  return '${FormatCnx.nombre(nombre)} FCFA';
}

// Membres affichés côté client : ceux mis en avant, ou tous si le serveur ne le précise pas.
List<MembreProjet> membresMisEnAvant(List<MembreProjet> membres) {
  final estConnu = membres.any((m) => m.misEnAvant != null);
  return estConnu ? membres.where((m) => m.misEnAvant == true).toList() : membres;
}

// Étapes de la frise du cycle d'affaire.
const etapesCycle = [
  (cle: 'opportunite', libelle: 'Opportunité', detail: 'Discussion'),
  (cle: 'evaluation', libelle: 'Évaluation', detail: 'Analyse'),
  (
    cle: 'initialisation',
    libelle: 'Initialisation',
    detail: 'Kick-off meeting (Ouverture) · Discover',
  ),
  (cle: 'realisation', libelle: 'Réalisation', detail: 'Design · Develop · Deploy'),
  (cle: 'cloture', libelle: 'Clôturé', detail: 'Kick-off (Fermeture)'),
  (cle: 'rex', libelle: 'Rex', detail: 'Amélioration du projet'),
];

// Date de début de chaque étape : date affichée par l'équipe CNX, sinon le
// premier passage dans l'historique, puis les dates de passage connues.
Map<String, DateTime> datesDuCycle(AffairePipeline affaire) {
  final dates = <String, DateTime>{};
  for (final changement in affaire.historique) {
    final actuelle = dates[changement.statut];
    if (actuelle == null || changement.date.isBefore(actuelle)) {
      dates[changement.statut] = changement.date;
    }
  }
  final opportunite = affaire.devenueOpportuniteLe ?? affaire.creeLe;
  final initialisation = affaire.devenuProjetLe ?? affaire.dateDebut;
  if (opportunite != null) dates.putIfAbsent('opportunite', () => opportunite);
  if (affaire.devenueOffreLe != null) {
    dates.putIfAbsent('evaluation', () => affaire.devenueOffreLe!);
  }
  if (initialisation != null) dates.putIfAbsent('initialisation', () => initialisation);
  dates.addAll(affaire.datesEtapes);
  return dates;
}

// Position de l'étape actuelle dans la frise (-1 si inconnue).
int indexEtapeActuelle(String statut) => etapesCycle.indexWhere((etape) => etape.cle == statut);

String libelleEtat(String? statut) => switch (statut) {
  'termine' => 'Terminé',
  'en_cours' => 'En cours',
  'en_retard' => 'En retard',
  'a_faire' => 'À faire',
  _ => 'À venir',
};

Color couleurEtat(String? statut) => switch (statut) {
  'termine' => const Color(0xFF077A44),
  'en_cours' => const Color(0xFF3B4BB8),
  'en_retard' => const Color(0xFFB42318),
  _ => const Color(0xFF6B7280),
};

// Phase en cours, sinon la dernière terminée.
String? phaseCourante(List<Phase> phases) {
  final enCours = phases.where((p) => p.statut == 'en_cours').firstOrNull;
  if (enCours != null) return enCours.libelle;
  return phases.where((p) => p.statut == 'termine').lastOrNull?.libelle;
}

// Avancement : celui du serveur, sinon la part de sprints terminés.
int? avancement(AffairePipeline affaire, List<SprintProjet> sprints) {
  if (affaire.pourcentage != null) return affaire.pourcentage!.clamp(0, 100);
  if (sprints.isEmpty) return null;
  return (sprints.where((s) => s.statut == 'termine').length * 100 / sprints.length).round();
}
