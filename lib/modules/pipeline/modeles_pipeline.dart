import 'dart:convert';

import '../../noyau/configuration/environnement.dart';
import '../../noyau/format/texte_html.dart';

// Affaire du pipeline (opportunité, offre ou projet) et ses éléments, tels que
// renvoyés par GET /projects, GET /projects/{id} et les routes des phases.

DateTime? _date(Object? valeur) =>
    valeur is String && valeur.isNotEmpty ? DateTime.tryParse(valeur)?.toLocal() : null;

int? _entier(Object? valeur) => valeur is int ? valeur : int.tryParse('${valeur ?? ''}');

String? _texte(Object? valeur) =>
    valeur is String && valeur.trim().isNotEmpty ? valeur.trim() : null;

List<Map<String, dynamic>> _liste(Object? valeur) =>
    valeur is List ? valeur.whereType<Map<String, dynamic>>().toList() : const [];

// Membre de l'équipe d'une affaire.
class MembreProjet {
  const MembreProjet({required this.id, required this.nom, this.role, this.misEnAvant});

  final int id;
  final String nom;
  final String? role;

  // null quand le serveur n'envoie pas l'information.
  final bool? misEnAvant;

  factory MembreProjet.depuisJson(Map<String, dynamic> json) {
    final pivot = json['pivot'];
    final drapeau = pivot is Map ? pivot['is_featured'] : null;
    final nomComplet =
        _texte(json['full_name']) ??
        '${json['first_name'] ?? ''} ${json['last_name'] ?? ''}'.trim();
    return MembreProjet(
      id: _entier(json['id']) ?? 0,
      nom: nomComplet.isEmpty ? 'Membre' : nomComplet,
      role: _texte(json['role']) ?? (pivot is Map ? _texte(pivot['role']) : null),
      misEnAvant: drapeau == null ? null : (drapeau == true || drapeau == 1 || drapeau == '1'),
    );
  }
}

// Passage d'une étape à l'autre (status_history).
class ChangementStatut {
  const ChangementStatut({required this.statut, required this.date});

  final String statut;
  final DateTime date;
}

class AffairePipeline {
  const AffairePipeline({
    required this.id,
    required this.nom,
    required this.statut,
    this.etapeServeur,
    this.priorite,
    this.statutPublication,
    this.archive = false,
    this.client,
    this.categorie,
    this.description,
    this.dateFin,
    this.budget,
    this.pourcentage,
    this.membres = const [],
    this.idDiscussion,
    this.referent,
    this.idReferent,
    this.historique = const [],
    this.datesEtapes = const {},
    this.creeLe,
    this.devenueOpportuniteLe,
    this.devenueOffreLe,
    this.devenuProjetLe,
    this.dateDebut,
    this.idClientPrincipal,
    this.offreValideeLe,
    this.cheminCharte,
    this.photo,
    this.cheminBusinessCase,
    this.champsBruts = const {},
    this.documentsEpingles = const [],
  });

  final int id;
  final String nom;

  // opportunite, evaluation, initialisation, realisation, cloture ou rex.
  final String statut;

  // « Opportunité », « Offre » ou « Projet » quand le serveur le précise (pipelineStage).
  final String? etapeServeur;
  final String? priorite;
  final String? statutPublication;
  final bool archive;
  final String? client;
  final String? categorie;
  final String? description;
  final DateTime? dateFin;

  // Montant brut : nombre, ou texte libre pour les anciennes affaires.
  final Object? budget;

  // Avancement calculé par le serveur, quand il l'envoie.
  final int? pourcentage;
  final List<MembreProjet> membres;
  final int? idDiscussion;
  final String? referent;

  // Référent CNX : ses créneaux passent en priorité pour un rendez-vous du projet.
  final int? idReferent;
  final List<ChangementStatut> historique;

  // Date affichée de chaque étape (pipeline_stage_dates), corrigée par l'équipe CNX.
  final Map<String, DateTime> datesEtapes;
  final DateTime? creeLe;
  final DateTime? devenueOpportuniteLe;
  final DateTime? devenueOffreLe;
  final DateTime? devenuProjetLe;
  final DateTime? dateDebut;

  // Client principal d'une offre : lui seul peut la valider.
  final int? idClientPrincipal;
  final DateTime? offreValideeLe;

  // La charte et le business case ont leur propre route de téléchargement.
  final String? cheminCharte;

  // Image de présentation du projet : image_url, sinon le chemin « image » du stockage, comme le site.
  final String? photo;
  final String? cheminBusinessCase;

  // Réponse complète : chaque rubrique de documents est un champ nommé d'après son code.
  final Map<String, dynamic> champsBruts;

  // Documents épinglés dans les documents généraux depuis une phase, une tâche ou la discussion.
  final List<DocumentGeneral> documentsEpingles;

  factory AffairePipeline.depuisJson(Map<String, dynamic> json) {
    final types = _liste(json['project_types']).map((t) => _texte(t['label'])).whereType<String>();
    final referent = json['referent'];
    return AffairePipeline(
      id: _entier(json['id']) ?? 0,
      nom: _texte(json['name']) ?? 'Sans nom',
      statut: (json['status'] as String? ?? '').toLowerCase(),
      etapeServeur: _texte(json['pipelineStage']),
      priorite: _texte(json['priority']),
      statutPublication: _texte(json['publication_status']),
      archive: json['archived'] == true || json['archived'] == 1,
      client: _texte(json['client_name']),
      categorie: _texte(json['category']) ?? (types.isEmpty ? null : types.join(', ')),
      description: _texte(json['description']),
      dateFin: _date(json['end_date']),
      budget: json['budget_amount'] ?? json['budget'],
      pourcentage: (json['project_percentage'] as num?)?.round(),
      membres: _liste(json['users']).map(MembreProjet.depuisJson).toList(),
      idDiscussion: _entier(json['discussion_id']),
      referent: referent is Map ? _texte(referent['full_name']) ?? _texte(referent['name']) : null,
      idReferent: referent is Map ? _entier(referent['id']) : _entier(json['referent_id']),
      historique: [
        for (final entree in _liste(json['status_history']))
          if (_date(entree['changed_at']) != null)
            ChangementStatut(
              statut: '${entree['status']}'.toLowerCase(),
              date: _date(entree['changed_at'])!,
            ),
      ],
      datesEtapes: _lireDatesEtapes(json['pipeline_stage_dates']),
      creeLe: _date(json['created_at']),
      devenueOpportuniteLe: _date(json['became_opportunity_at']),
      devenueOffreLe: _date(json['became_offer_at']),
      devenuProjetLe: _date(json['became_project_at']),
      dateDebut: _date(json['start_date']),
      idClientPrincipal: _entier(json['client_principal_id']),
      offreValideeLe: _date(json['offer_validated_at']),
      cheminCharte: _texte(json['chart']),
      photo: _adresseImage(json['image_url'] ?? json['image']),
      cheminBusinessCase: _texte(json['business_case_file']),
      champsBruts: json,
      documentsEpingles: _liste(
        json['featured_documents'],
      ).map(DocumentGeneral.depuisEpingle).toList(),
    );
  }

  // Documents d'une rubrique (champ texte JSON, liste de chemins ou d'objets).
  List<DocumentGeneral> documentsDeRubrique(String code, String libelle) {
    var brut = champsBruts[code];
    if (brut is String) {
      try {
        final lu = jsonDecode(brut);
        brut = lu is List ? lu : [brut];
      } on FormatException {
        brut = brut.trim().isEmpty ? const [] : [brut];
      }
    }
    if (brut is! List) return const [];
    return [
      for (final (index, element) in brut.indexed)
        ?DocumentGeneral.depuisRubrique(element, code, libelle, index),
    ];
  }

  // Deux formes possibles : liste [{ stage, display_date }] ou objet indexé par étape.
  static Map<String, DateTime> _lireDatesEtapes(Object? brutes) {
    final dates = <String, DateTime>{};
    void lire(String etape, Object? entree) {
      final date = entree is Map
          ? _date(entree['display_date']) ?? _date(entree['real_date'])
          : null;
      if (date != null) dates[etape.toLowerCase()] = date;
    }

    if (brutes is List) {
      for (final entree in brutes.whereType<Map>()) {
        if (entree['stage'] is String) lire(entree['stage'] as String, entree);
      }
    } else if (brutes is Map) {
      brutes.forEach((etape, entree) => lire('$etape', entree));
    }
    return dates;
  }
}

class Phase {
  const Phase({
    required this.id,
    required this.libelle,
    required this.ordre,
    this.statut,
    this.description,
  });

  final int id;
  final String libelle;
  final int ordre;

  // a_venir, en_cours ou termine.
  final String? statut;
  final String? description;

  factory Phase.depuisJson(Map<String, dynamic> json) => Phase(
    id: _entier(json['id']) ?? 0,
    libelle: _texte(json['label']) ?? 'Phase',
    ordre: _entier(json['order']) ?? 0,
    statut: _texte(json['status']),
    description: _texte(json['description']),
  );
}

class SprintProjet {
  const SprintProjet({
    required this.id,
    required this.nom,
    required this.ordre,
    this.idPhase,
    this.statut,
    this.debut,
    this.fin,
  });

  final int id;
  final String nom;
  final int ordre;
  final int? idPhase;

  // a_venir, en_cours, en_retard ou termine.
  final String? statut;
  final DateTime? debut;
  final DateTime? fin;

  factory SprintProjet.depuisJson(Map<String, dynamic> json) => SprintProjet(
    id: _entier(json['id']) ?? 0,
    nom: _texte(json['name']) ?? 'Sprint',
    ordre: _entier(json['order']) ?? 0,
    idPhase: _entier(json['phase_id']),
    statut: _texte(json['status']),
    debut: _date(json['start_date']),
    fin: _date(json['end_date']),
  );
}

class Tache {
  const Tache({
    required this.id,
    required this.libelle,
    required this.ordre,
    this.idSprint,
    this.idParent,
    this.statut,
    this.terminee = false,
    this.echeance,
    this.idResponsable,
  });

  final int id;
  final String libelle;
  final int ordre;
  final int? idSprint;

  // Une sous-tâche est rattachée à sa tâche parente.
  final int? idParent;

  // a_faire, en_cours ou termine.
  final String? statut;
  final bool terminee;
  final DateTime? echeance;
  final int? idResponsable;

  factory Tache.depuisJson(Map<String, dynamic> json) => Tache(
    id: _entier(json['id']) ?? 0,
    libelle: _texte(json['label']) ?? 'Tâche',
    ordre: _entier(json['order']) ?? 0,
    idSprint: _entier(json['sprint_id']),
    idParent: _entier(json['parent_task_id']),
    statut: _texte(json['status']),
    terminee: json['done'] == true || json['done'] == 1,
    echeance: _date(json['due_date']),
    idResponsable: _entier(json['assigned_user_id']),
  );
}

// Message de l'onglet Échanges (GET /messages?discussion_id=…).
class MessageProjet {
  const MessageProjet({
    required this.id,
    required this.contenu,
    required this.idAuteur,
    required this.nomAuteur,
    required this.date,
    this.supprime = false,
    this.modifie = false,
    this.piecesJointes = const [],
  });

  final int id;

  // Texte brut, sans les balises HTML de l'éditeur du site web.
  final String contenu;
  final int idAuteur;
  final String nomAuteur;
  final DateTime date;
  final bool supprime;
  final bool modifie;
  final List<PieceJointe> piecesJointes;

  factory MessageProjet.depuisJson(Map<String, dynamic> json) {
    final auteur = json['sender'];
    return MessageProjet(
      id: _entier(json['id']) ?? 0,
      contenu: texteSansHtml(json['content'] as String? ?? ''),
      idAuteur: _entier(json['sender_id']) ?? (auteur is Map ? _entier(auteur['id']) ?? 0 : 0),
      nomAuteur: auteur is Map ? _texte(auteur['full_name']) ?? 'Utilisateur' : 'Utilisateur',
      date: _date(json['created_at']) ?? DateTime.now(),
      supprime: json['removed_at'] != null,
      modifie: json['edited_at'] != null,
      piecesJointes: PieceJointe.depuisMessage(json),
    );
  }
}

// Rubrique de documents d'un projet (GET /document-types) : charte, devis, factures, « Documents »…
class TypeDocumentProjet {
  const TypeDocumentProjet({required this.code, required this.libelle, required this.ordre});

  final String code;
  final String libelle;
  final int ordre;

  factory TypeDocumentProjet.depuisJson(Map<String, dynamic> json) => TypeDocumentProjet(
    code: _texte(json['code']) ?? '',
    libelle: _texte(json['label']) ?? _texte(json['name']) ?? '',
    ordre: _entier(json['display_order']) ?? 0,
  );
}

// Ligne des documents généraux : document d'une rubrique, ou document épinglé.
class DocumentGeneral {
  const DocumentGeneral({
    required this.cle,
    required this.nom,
    required this.rubrique,
    this.chemin,
    this.idDocument,
    this.date,
    this.auteur,
    this.epingle = false,
  });

  final String cle;
  final String nom;

  // Rubrique d'origine, ou source pour un document épinglé.
  final String rubrique;
  final String? chemin;
  final int? idDocument;
  final DateTime? date;
  final String? auteur;
  final bool epingle;

  static DocumentGeneral? depuisRubrique(Object? element, String code, String libelle, int index) {
    final objet = element is Map ? element : const {};
    final chemin = element is String ? element : _texte(objet['path']);
    if (chemin == null || chemin.isEmpty) return null;
    final auteur = objet['uploaded_by'];
    return DocumentGeneral(
      cle: '$code-$index-$chemin',
      nom: _texte(objet['name']) ?? _nomDepuisChemin(chemin),
      rubrique: libelle,
      chemin: chemin,
      idDocument: _entier(objet['document_id']),
      date: _date(objet['uploaded_at']),
      auteur: auteur is Map ? _texte(auteur['full_name']) : null,
    );
  }

  factory DocumentGeneral.depuisEpingle(Map<String, dynamic> json) {
    final chemin =
        _texte(json['url']) ??
        _texte(json['download_url']) ??
        _texte(json['file_url']) ??
        _texte(json['path']);
    final auteur = json['uploaded_by'] ?? json['owner'];
    return DocumentGeneral(
      cle: 'e${json['id']}',
      nom:
          _texte(json['name']) ??
          _texte(json['original_name']) ??
          (chemin == null ? 'Document' : _nomDepuisChemin(chemin)),
      rubrique: _texte(json['source_name']) ?? 'Épinglé',
      chemin: chemin,
      idDocument: _entier(json['id']),
      date: _date(json['featured_at']) ?? _date(json['created_at']),
      auteur: auteur is Map ? _texte(auteur['full_name']) : null,
      epingle: true,
    );
  }

  String get extension => nom.contains('.') ? nom.split('.').last.toLowerCase() : '';
}

// Pièce jointe d'un message des échanges.
class PieceJointe {
  const PieceJointe({required this.nom, required this.adresses});

  final String nom;

  // Adresses à essayer pour la télécharger, dans l'ordre.
  final List<String> adresses;

  static List<PieceJointe> depuisMessage(Map<String, dynamic> message) {
    final brutes = [
      if (message['attachment'] is Map) message['attachment'] as Map,
      ...?(message['attachments'] as List?)?.whereType<Map>(),
    ];
    return [
      for (final piece in brutes)
        if (_premier(piece, ['url', 'file_url', 'full_url', 'path', 'file_path'])
            case final chemin?)
          PieceJointe(
            nom:
                _premier(piece, [
                  'name',
                  'original_name',
                  'original_filename',
                  'file_name',
                  'filename',
                ]) ??
                _nomDepuisChemin(chemin),
            adresses: [
              if (piece['id'] != null)
                piece['linked_from_drive'] == true
                    ? '/documents/${piece['id']}/download'
                    : '/messages/${message['id']}/attachments/${piece['id']}/download',
              Environnement.urlFichier(chemin),
            ],
          ),
    ];
  }

  static String? _premier(Map piece, List<String> cles) => cles
      .map((cle) => piece[cle])
      .whereType<String>()
      .where((v) => v.trim().isNotEmpty)
      .firstOrNull;
}

String _nomDepuisChemin(String chemin) {
  final dernier = chemin.split('?').first.split('/').last;
  try {
    return Uri.decodeComponent(dernier);
  } on ArgumentError {
    return dernier;
  }
}

// Adresse complète de l'image : un chemin du stockage est complété comme urlFichier() du site.
String? _adresseImage(Object? valeur) {
  final texte = _texte(valeur)?.replaceAll(r'\', '/').replaceFirst(RegExp('^public/'), '');
  return texte == null ? null : Environnement.urlFichier(texte);
}
