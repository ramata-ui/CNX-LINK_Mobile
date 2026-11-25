import 'dart:ui';

import 'package:intl/intl.dart';

import '../../noyau/format/format_cnx.dart';
import '../annonces/modeles_annonces.dart';
import 'modeles_tableau_de_bord.dart';

// Calculs du tableau de bord, repris des règles du site web
// (fonctionnalites/tableau-de-bord). Fonctions pures, testées sans serveur.

// Tranche d'un anneau de répartition.
class Tranche {
  const Tranche({required this.libelle, required this.valeur, required this.couleur});

  final String libelle;
  final int valeur;
  final Color couleur;
}

// Point de la courbe d'activité : un jour et le nombre d'éléments créés.
class PointActivite {
  const PointActivite({required this.libelle, required this.jour, required this.valeur});

  final String libelle;
  final DateTime jour;
  final int valeur;
}

// Ligne des listes « Activités récentes ».
class Activite {
  const Activite({
    required this.titre,
    required this.source,
    required this.couleur,
    required this.date,
    this.chemin,
  });

  final String titre;
  final String source;
  final Color couleur;
  final DateTime date;
  final String? chemin;
}

// ----- Requêtes -----

const _statutsSupport = {
  'pending': (libelle: 'En attente', couleur: Color(0xFFF59E0B)),
  'approved': (libelle: 'Approuvé', couleur: Color(0xFF22C55E)),
  'rejected': (libelle: 'Rejetée', couleur: Color(0xFFEF4444)),
  'cancelled': (libelle: 'Annulée', couleur: Color(0xFF6B7280)),
  'treated': (libelle: 'Traité', couleur: Color(0xFF0F766E)),
  'in_progress': (libelle: 'En cours', couleur: Color(0xFF3B82F6)),
};

// Anciens libellés français encore renvoyés par certaines requêtes.
const _aliasStatuts = {
  'approuvé': 'approved',
  'rejettée': 'rejected',
  'rejetée': 'rejected',
  'annulée': 'cancelled',
  'en_cours': 'in_progress',
};

String cleStatut(String statut) => _aliasStatuts[statut.toLowerCase()] ?? statut.toLowerCase();

String libelleStatutRequete(String statut) {
  final cle = cleStatut(statut);
  final connu = _statutsSupport[cle];
  if (connu != null) return connu.libelle;
  return cle.isEmpty ? '—' : cle[0].toUpperCase() + cle.substring(1).replaceAll('_', ' ');
}

// Requête adressée au compte : destinataire ou agent assigné.
// Sans liste de destinataires (ancienne réponse), on suppose « oui » hors entreprise.
bool estAdresseeA(Requete requete, int idUtilisateur, {required bool siInconnu}) {
  final destinataires = requete.idsDestinataires;
  if (destinataires == null) return siInconnu;
  return destinataires.contains(idUtilisateur) || requete.idAgent == idUtilisateur;
}

// Carte « Requêtes reçues en attente » : en attente, reçue par le compte,
// hors requêtes qu'il a créées et hors CNX ONE.
bool estEnAttentePourClient(
  Requete requete,
  int idUtilisateur, {
  required bool estMembreEntreprise,
}) {
  return cleStatut(requete.statut) == 'pending' &&
      requete.source != 'cnxone' &&
      requete.idCreateur != idUtilisateur &&
      estAdresseeA(requete, idUtilisateur, siInconnu: !estMembreEntreprise);
}

// Anneau « Requêtes par statut » : requêtes créées par le compte. Les quatre
// premiers statuts apparaissent même à zéro.
List<Tranche> repartirRequetes(List<Requete> requetes, int idUtilisateur) {
  final parStatut = <String, int>{'pending': 0, 'approved': 0, 'rejected': 0, 'cancelled': 0};
  for (final requete in requetes.where((r) => r.idCreateur == idUtilisateur)) {
    if (requete.statut.isEmpty) continue;
    final cle = cleStatut(requete.statut);
    parStatut[cle] = (parStatut[cle] ?? 0) + 1;
  }
  return [
    for (final entree in parStatut.entries)
      Tranche(
        libelle: libelleStatutRequete(entree.key),
        valeur: entree.value,
        couleur: _statutsSupport[entree.key]?.couleur ?? const Color(0xFF6B7280),
      ),
  ];
}

// Les requêtes les plus récentes, pour « Requêtes récentes ».
List<Requete> requetesRecentes(List<Requete> requetes, {int nombre = 4}) {
  final triees = [...requetes]
    ..sort((a, b) => (b.creeLe ?? DateTime(0)).compareTo(a.creeLe ?? DateTime(0)));
  return triees.take(nombre).toList();
}

// ----- Projets -----

// Affaire visible côté client : créée par lui, ou publiée et lui étant assignée.
bool estVisibleDuClient(Projet projet, int idUtilisateur) {
  if (projet.creePar == idUtilisateur) return true;
  final publiee = projet.statutPublication == null || projet.statutPublication == 'publie';
  return publiee &&
      (projet.idsMembres.contains(idUtilisateur) || projet.idClientPrincipal == idUtilisateur);
}

bool _estOpportuniteOuOffre(Projet projet) =>
    projet.type == 'opportunite' || projet.type == 'offre';

// Projet en cours : Initialisation ou Réalisation (ni opportunité, ni offre, ni clôturé).
bool estProjetEnCours(Projet projet) =>
    !_estOpportuniteOuOffre(projet) &&
    (projet.statut == 'initialisation' || projet.statut == 'realisation');

const libellesEtapes = {
  'opportunite': 'Opportunité',
  'evaluation': 'Évaluation',
  'initialisation': 'Initialisation',
  'realisation': 'Réalisation',
  'cloture': 'Clôturé',
  'rex': 'REX',
};

String libelleStatutProjet(Projet projet) {
  if (projet.type == 'opportunite') return 'Opportunité';
  if (projet.type == 'offre') return 'Offre';
  return libellesEtapes[projet.statut] ?? projet.statut;
}

String etapeSuivante(Projet projet) {
  if (projet.type == 'opportunite' || projet.statut == 'opportunite') return 'Évaluation';
  if (projet.type == 'offre' || projet.statut == 'evaluation') return 'Initialisation';
  return switch (projet.statut) {
    'initialisation' => 'Réalisation',
    'realisation' => 'Clôturé',
    'cloture' => 'REX',
    'rex' => 'Terminé',
    _ => '—',
  };
}

// Part des sprints terminés, de 0 à 100 ; null sans sprint.
int? pourcentageSprints(List<Sprint> sprints) {
  if (sprints.isEmpty) return null;
  final termines = sprints.where((s) => s.statut == 'termine').length;
  return (termines * 100 / sprints.length).round();
}

// « Sprint 2 en cours », « Sprint 3 à venir » ou « 4/4 sprints terminés ».
String? resumeSprints(List<Sprint> sprints) {
  if (sprints.isEmpty) return null;
  for (final statut in ['en_retard', 'en_cours']) {
    final sprint = sprints.where((s) => s.statut == statut).firstOrNull;
    if (sprint != null) return '${sprint.nom} ${statut == 'en_retard' ? 'en retard' : 'en cours'}';
  }
  final aVenir = sprints.where((s) => s.statut == null || s.statut == 'a_venir').firstOrNull;
  if (aVenir != null) return '${aVenir.nom} à venir';
  final termines = sprints.where((s) => s.statut == 'termine').length;
  return '$termines/${sprints.length} sprints terminés';
}

// ----- Annonces -----

// Carte « Annonces publiées » : publiées depuis le début du mois.
int annoncesDuMois(List<Annonce> annonces, DateTime maintenant) {
  final debutMois = DateTime(maintenant.year, maintenant.month);
  return annonces
      .where(
        (annonce) =>
            annonce.estPubliee && annonce.creeLe != null && annonce.creeLe!.isAfter(debutMois),
      )
      .length;
}

List<Annonce> annoncesMisesEnAvant(List<Annonce> annonces) {
  final publiees = annonces.where((annonce) => annonce.estPubliee && annonce.miseEnAvant);
  final videos = publiees.where((annonce) => annonce.estVideo);
  return [
    ...videos.where((annonce) => annonce.titre.toLowerCase().contains('bienvenue')),
    ...videos.where((annonce) => !annonce.titre.toLowerCase().contains('bienvenue')),
    ...publiees.where((annonce) => !annonce.estVideo),
  ];
}

// ----- Documents -----

const _typeParExtension = {
  'pdf': 'pdf',
  'jpg': 'image',
  'jpeg': 'image',
  'png': 'image',
  'gif': 'image',
  'webp': 'image',
  'svg': 'image',
  'mp4': 'video',
  'webm': 'video',
  'mov': 'video',
  'avi': 'video',
  'doc': 'word',
  'docx': 'word',
  'xls': 'sheet',
  'xlsx': 'sheet',
  'csv': 'sheet',
  'ppt': 'slides',
  'pptx': 'slides',
};

const _types = {
  'pdf': (libelle: 'PDF', couleur: Color(0xFFB53434)),
  'image': (libelle: 'Images', couleur: Color(0xFF6B7280)),
  'video': (libelle: 'Vidéos', couleur: Color(0xFF111928)),
  'word': (libelle: 'Documents Word', couleur: Color(0xFF3B4BB8)),
  'sheet': (libelle: 'Tableurs', couleur: Color(0xFF077A44)),
  'slides': (libelle: 'Présentations', couleur: Color(0xFFB4531F)),
  'other': (libelle: 'Autres', couleur: Color(0xFF8D97A5)),
};

String typeDocument(DocumentResume document) =>
    _typeParExtension[document.extensionReelle] ?? 'other';

// Niveau d'un document de projet hérité, comme le site web (documents/utilitaires/meta-documents.ts) ;
// null hors projet : ces documents restent toujours visibles.
enum NiveauDocumentProjet { tactique, strategique, operationnel }

const _motsTactiques = ['business_case', 'charte', 'livrable'];
const _motsTactiquesFichier = ['business_case', 'chart', 'charte', 'livrable'];
const _motsStrategiques = [
  'contrat',
  'tdr',
  'offre',
  'lettre_commande',
  'lettre_administrative',
  'lettre_acceptation',
  'devis',
  'facture',
];
const _typesStrategiques = [
  'contracts',
  'tdr',
  'offers',
  'order_letters',
  'administrative_letters',
  'quotes',
  'invoices',
];
const _motsStrategiquesFichier = [
  'contrat',
  'contract',
  'tdr',
  'offre',
  'offer',
  'order_letter',
  'administrative_letter',
  'devis',
  'quote',
  'facture',
  'invoice',
];

const _accents = {
  'à': 'a', 'â': 'a', 'ä': 'a', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', 'î': 'i', //
  'ï': 'i', 'ô': 'o', 'ö': 'o', 'ù': 'u', 'û': 'u', 'ü': 'u', 'ç': 'c',
};

String _simplifier(String texte) =>
    texte.toLowerCase().split('').map((c) => _accents[c] ?? c).join();

NiveauDocumentProjet? niveauDocumentProjet(DocumentResume document) {
  if (document.typeSource != 'project' && document.typeSource != 'projet') return null;
  String code(String? valeur) => valeur == null || valeur.trim().isEmpty
      ? ''
      : _simplifier(valeur.trim()).replaceAll(RegExp(r'\s+'), '_');
  final libelle = code(document.libelleDocument);
  final type = code(document.typeDocument);
  final fichier = _simplifier(document.url ?? '');
  final titre = _simplifier(document.titre);
  bool contient(List<String> champs, List<String> mots) =>
      champs.any((champ) => mots.any(champ.contains));
  if (contient([libelle, type], _motsTactiques) ||
      contient([fichier, titre], _motsTactiquesFichier)) {
    return NiveauDocumentProjet.tactique;
  }
  if (contient([libelle, type], _motsStrategiques) ||
      _typesStrategiques.contains(type) ||
      contient([fichier, titre], _motsStrategiquesFichier)) {
    return NiveauDocumentProjet.strategique;
  }
  return NiveauDocumentProjet.operationnel;
}

// Statuts qui voient chaque niveau (règle provisoire du site web) ; les rôles d'entreprise voient tout.
const _rolesEntreprise = ['client-manager-admin', 'client-manager', 'client-collaborateur'];
const _statutsParNiveau = {
  NiveauDocumentProjet.tactique: [
    'super-admin',
    'admin',
    'sponsor',
    'copil',
    'client',
    'client-promoter',
    'prospect',
    'assistant',
    'partenaire', //
  ],
  NiveauDocumentProjet.strategique: [
    'super-admin', 'admin', 'sponsor', 'client', 'client-promoter', 'prospect', 'assistant', //
  ],
  NiveauDocumentProjet.operationnel: [
    'super-admin',
    'admin',
    'sponsor',
    'copil',
    'cso',
    'cs',
    'client',
    'client-promoter',
    'prospect',
    'assistant', //
    'partenaire',
  ],
};

bool _estVisible(NiveauDocumentProjet? niveau, String? statut) =>
    niveau == null ||
    _rolesEntreprise.contains(statut) ||
    _statutsParNiveau[niveau]!.contains(statut);

// Documents hérités que le compte peut voir, selon le niveau des documents de projet.
List<DocumentResume> documentsVisibles(List<DocumentResume> herites, String? statut) => [
  for (final document in herites)
    if (_estVisible(niveauDocumentProjet(document), statut)) document,
];

// Documents hérités sans ceux déjà présents dans le module Documents (comptés une seule fois).
List<DocumentResume> heritesSansDoublons(List<DocumentResume> herites, List<DocumentResume> geres) {
  final nomsGeres = geres.map((d) => d.nomStocke).where((nom) => nom.isNotEmpty).toSet();
  return herites.where((d) => !nomsGeres.contains(d.nomStocke)).toList();
}

// Anneau « Documents par catégorie », dans l'ordre d'apparition des types.
List<Tranche> repartirDocuments(List<DocumentResume> documents) {
  final compteurs = <String, int>{};
  for (final document in documents) {
    final type = typeDocument(document);
    compteurs[type] = (compteurs[type] ?? 0) + 1;
  }
  return [
    for (final entree in compteurs.entries)
      Tranche(
        libelle: _types[entree.key]!.libelle,
        valeur: entree.value,
        couleur: _types[entree.key]!.couleur,
      ),
  ];
}

// ----- Activité -----

// Nombre d'éléments créés par jour sur les [jours] derniers jours (7 ou 30).
List<PointActivite> courbeActivite(
  Iterable<DateTime?> dates, {
  required int jours,
  required DateTime maintenant,
}) {
  final aujourdHui = DateTime(maintenant.year, maintenant.month, maintenant.day);
  final format = DateFormat(jours == 7 ? 'E' : 'dd/MM', 'fr_FR');
  final points = [
    for (var decalage = jours - 1; decalage >= 0; decalage--)
      aujourdHui.subtract(Duration(days: decalage)),
  ];
  final compteurs = {for (final jour in points) jour: 0};
  for (final date in dates) {
    if (date == null) continue;
    final jour = DateTime(date.year, date.month, date.day);
    if (compteurs.containsKey(jour)) compteurs[jour] = compteurs[jour]! + 1;
  }
  return [
    for (final jour in points)
      PointActivite(libelle: format.format(jour), jour: jour, valeur: compteurs[jour]!),
  ];
}

// Les activités les plus récentes, toutes sources confondues.
List<Activite> activitesRecentes(Iterable<Activite> activites, {int nombre = 5}) {
  final triees = [...activites]..sort((a, b) => b.date.compareTo(a.date));
  return triees.take(nombre).toList();
}

String momentRelatif(DateTime date, DateTime maintenant) {
  final ecart = maintenant.difference(date);
  if (ecart.inMinutes < 1) return "à l'instant";
  if (ecart.inMinutes < 60) return 'il y a ${ecart.inMinutes} min';
  if (ecart.inHours < 24) return 'il y a ${ecart.inHours} h';
  if (ecart.inDays < 7) return 'il y a ${ecart.inDays} j';
  return FormatCnx.jourMois(date);
}
