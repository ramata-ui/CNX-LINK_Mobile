// Données lues par le tableau de bord, réduites aux champs utiles.
// Les mêmes réponses de l'API serviront aux modules Pipeline, Support, Documents et Annonces.

DateTime? _date(Object? valeur) => valeur is String ? DateTime.tryParse(valeur)?.toLocal() : null;

int? _entier(Object? valeur) => valeur is int ? valeur : int.tryParse('${valeur ?? ''}');

List<int> _ids(Object? liste) =>
    liste is List ? liste.whereType<Map>().map((e) => _entier(e['id'])).whereType<int>().toList() : const [];

// Projet, offre ou opportunité (GET /projects).
class Projet {
  const Projet({
    required this.id,
    required this.nom,
    required this.statut,
    this.type,
    this.creeLe,
    this.creePar,
    this.statutPublication,
    this.idsMembres = const [],
    this.idClientPrincipal,
  });

  final int id;
  final String nom;

  // Étape du cycle : opportunite, evaluation, initialisation, realisation, cloture, rex.
  final String statut;
  final String? type;
  final DateTime? creeLe;
  final int? creePar;
  final String? statutPublication;
  final List<int> idsMembres;
  final int? idClientPrincipal;

  factory Projet.depuisJson(Map<String, dynamic> json) => Projet(
        id: _entier(json['id']) ?? 0,
        nom: json['name'] as String? ?? '',
        statut: (json['status'] as String? ?? '').toLowerCase(),
        type: json['type'] as String?,
        creeLe: _date(json['created_at']),
        creePar: _entier(json['created_by']),
        statutPublication: json['publication_status'] as String?,
        idsMembres: _ids(json['users']),
        idClientPrincipal: _entier(json['client_principal_id']),
      );
}

// Demande de support (GET /requests).
class Requete {
  const Requete({
    required this.id,
    required this.sujet,
    required this.statut,
    this.numero,
    this.creeLe,
    this.idCreateur,
    this.nomCreateur,
    this.source,
    this.idsDestinataires,
    this.idAgent,
  });

  final int id;
  final String sujet;

  // pending, approved, rejected, cancelled, treated…
  final String statut;
  final String? numero;
  final DateTime? creeLe;
  final int? idCreateur;
  final String? nomCreateur;
  final String? source;

  // null quand l'API n'envoie pas la liste (ancienne réponse).
  final List<int>? idsDestinataires;
  final int? idAgent;

  factory Requete.depuisJson(Map<String, dynamic> json) {
    final createur = json['creator'];
    final agent = json['assigned_agent'];
    return Requete(
      id: _entier(json['id']) ?? 0,
      sujet: json['subject'] as String? ?? '',
      statut: (json['status'] as String? ?? '').toLowerCase(),
      numero: json['ticket_number'] as String?,
      creeLe: _date(json['created_at']),
      idCreateur: createur is Map ? _entier(createur['id']) : null,
      nomCreateur: createur is Map ? createur['full_name'] as String? : null,
      source: json['source'] as String?,
      idsDestinataires: json['recipients'] is List ? _ids(json['recipients']) : null,
      idAgent: agent is Map ? _entier(agent['id']) : null,
    );
  }
}

// Annonce (GET /events).
class Evenement {
  const Evenement({required this.id, required this.titre, this.statut, this.creeLe, this.nomCreateur});

  final int id;
  final String titre;
  final String? statut;
  final DateTime? creeLe;
  final String? nomCreateur;

  factory Evenement.depuisJson(Map<String, dynamic> json) {
    final createur = json['creator'];
    return Evenement(
      id: _entier(json['id']) ?? 0,
      titre: json['title'] as String? ?? '',
      statut: json['status'] as String?,
      creeLe: _date(json['created_at']),
      nomCreateur: createur is Map ? createur['full_name'] as String? : null,
    );
  }
}

// Document du module Documents (GET /documents) ou hérité des autres modules (GET /user-media).
class DocumentResume {
  const DocumentResume({
    required this.titre,
    this.url,
    this.extension,
    this.creeLe,
    this.nomAuteur,
    this.typeSource,
    this.libelleDocument,
    this.typeDocument,
  });

  final String titre;
  final String? url;
  final String? extension;
  final DateTime? creeLe;
  final String? nomAuteur;

  // Champs des documents hérités (/user-media), pour le niveau d'un document de projet.
  final String? typeSource;
  final String? libelleDocument;
  final String? typeDocument;

  // Nom du fichier stocké, sert à ne pas compter deux fois le même document.
  String get nomStocke {
    final dernier = (url ?? '').split('?').first.split('#').first.split('/').last;
    try {
      return Uri.decodeComponent(dernier);
    } on ArgumentError {
      return dernier;
    }
  }

  String get extensionReelle {
    final depuisChamp = extension?.trim().toLowerCase();
    if (depuisChamp != null && depuisChamp.isNotEmpty) return depuisChamp.replaceFirst('.', '');
    final nom = nomStocke.isNotEmpty ? nomStocke : titre;
    return nom.contains('.') ? nom.split('.').last.toLowerCase() : '';
  }

  factory DocumentResume.depuisDocument(Map<String, dynamic> json) => DocumentResume(
        titre: json['name'] as String? ?? json['title'] as String? ?? '',
        url: json['url'] as String?,
        extension: json['extension'] as String?,
        creeLe: _date(json['created_at']),
      );

  factory DocumentResume.depuisMedia(Map<String, dynamic> json) {
    final auteur = json['user'];
    return DocumentResume(
      titre: json['title'] as String? ?? '',
      url: json['url'] as String?,
      extension: json['extension'] as String?,
      creeLe: _date(json['created_at']) ?? _date(json['date']),
      nomAuteur: auteur is Map ? auteur['full_name'] as String? : null,
      typeSource: json['source_type'] as String?,
      libelleDocument: json['document_label'] as String?,
      typeDocument: json['document_type'] as String?,
    );
  }
}

// Sprint d'un projet (GET /projects/{id}/sprints).
class Sprint {
  const Sprint({required this.id, required this.nom, this.statut, this.idPhase});

  final int id;
  final String nom;

  // termine, en_cours, en_retard, a_venir.
  final String? statut;
  final int? idPhase;

  factory Sprint.depuisJson(Map<String, dynamic> json) => Sprint(
        id: _entier(json['id']) ?? 0,
        nom: json['name'] as String? ?? '',
        statut: json['status'] as String?,
        idPhase: _entier(json['phase_id']),
      );
}

// Sprints qu'un client peut voir : ceux des phases que le serveur lui renvoie.
class AvancementProjet {
  const AvancementProjet({required this.idsPhases, required this.sprints});

  final List<int> idsPhases;
  final List<Sprint> sprints;

  List<Sprint> get sprintsVisibles =>
      idsPhases.isEmpty ? sprints : sprints.where((s) => idsPhases.contains(s.idPhase)).toList();
}
