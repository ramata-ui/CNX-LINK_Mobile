import '../../noyau/format/texte_html.dart';

// Requêtes de support et leurs éléments, tels que renvoyés par GET /requests,
// GET /requests/{id}, GET /requests/{id}/comments, GET /support-categories et
// GET /request-priorities. Mêmes lectures que le site web (utilitaires/conversion.ts).

DateTime? _date(Object? valeur) =>
    valeur is String && valeur.isNotEmpty ? DateTime.tryParse(valeur)?.toLocal() : null;

int? _entier(Object? valeur) => valeur is int ? valeur : int.tryParse('${valeur ?? ''}');

String? _texte(Object? valeur) =>
    valeur is String && valeur.trim().isNotEmpty ? valeur.trim() : null;

// Identifiant strictement positif, sinon null.
int? _idPositif(Object? valeur) {
  final id = _entier(valeur);
  return id != null && id > 0 ? id : null;
}

List<Map<String, dynamic>> _liste(Object? valeur) =>
    valeur is List ? valeur.whereType<Map>().map(Map<String, dynamic>.from).toList() : const [];

// Auteur, destinataire ou agent d'une requête.
class PersonneRequete {
  const PersonneRequete({required this.id, required this.nom, this.email});

  final int? id;
  final String nom;
  final String? email;

  factory PersonneRequete.depuisJson(Map<String, dynamic> json) {
    final nomComplet =
        _texte(json['full_name']) ??
        _texte(json['name']) ??
        [_texte(json['first_name']), _texte(json['last_name'])].whereType<String>().join(' ');
    final email = _texte(json['email']);
    return PersonneRequete(
      id: _entier(json['id']),
      nom: nomComplet.isNotEmpty ? nomComplet : (email ?? ''),
      email: email,
    );
  }
}

// Pièce jointe d'une requête ou d'un commentaire : fichier déposé, ou document du Drive sans adresse.
class PieceJointeRequete {
  const PieceJointeRequete({this.url, this.nom, this.idDocument, this.idCommentaire});

  final String? url;
  final String? nom;
  final int? idDocument;

  // Commentaire porteur, pour sa route de téléchargement.
  final int? idCommentaire;

  // Nom affiché : celui de l'API, sinon le nom du fichier stocké.
  String get nomAffiche => nom ?? (nomStocke.isNotEmpty ? nomStocke : 'Pièce jointe');

  String get nomStocke {
    final dernier = (url ?? '').split('?').first.split('/').last;
    try {
      return Uri.decodeComponent(dernier);
    } on ArgumentError {
      return dernier;
    }
  }

  // Routes à essayer dans l'ordre, comme le site web : document du Drive,
  // commentaire porteur, ancienne route, puis document par son nom.
  List<String> get adresses {
    final nomFichier = nomStocke;
    return [
      if (idDocument != null) '/documents/$idDocument/download',
      if (idCommentaire != null) '/request-comments/$idCommentaire/download',
      if (nomFichier.isNotEmpty) '/requests/attachment/${Uri.encodeComponent(nomFichier)}',
      if (nomFichier.isNotEmpty && idCommentaire == null)
        '/download-document/${Uri.encodeComponent(nomFichier)}',
    ];
  }

  // Pièces jointes de la requête : attachments[], sinon l'ancienne pièce jointe unique.
  static List<PieceJointeRequete> depuisRequete(Map<String, dynamic> json) {
    final brutes = _liste(json['attachments']).isNotEmpty
        ? _liste(json['attachments'])
        : _liste(json['documents']);
    final fichiers = [
      for (final brute in brutes)
        PieceJointeRequete(
          url: _texte(brute['url']) ?? _texte(brute['path']),
          nom: _texte(brute['name']) ?? _texte(brute['original_name']),
          idDocument: _idPositif(brute['document_id'] ?? brute['id']),
        ),
    ].where((p) => p.url != null || p.idDocument != null).toList();
    if (fichiers.isNotEmpty) return fichiers;

    final document = json['document'] is Map
        ? Map<String, dynamic>.from(json['document'] as Map)
        : json['attachment_document'] is Map
        ? Map<String, dynamic>.from(json['attachment_document'] as Map)
        : const <String, dynamic>{};
    final url =
        _texte(json['attachment_url']) ??
        _texte(json['attachment_path']) ??
        _texte(document['url']);
    final idDocument = _idPositif(
      json['attachment_document_id'] ?? json['document_id'] ?? document['id'],
    );
    if (url == null && idDocument == null) return const [];
    return [
      PieceJointeRequete(
        url: url,
        nom: _texte(json['attachment_name']) ?? _texte(document['name']),
        idDocument: idDocument,
      ),
    ];
  }

  // Pièce jointe d'un commentaire, s'il en a une.
  static PieceJointeRequete? depuisCommentaire(Map<String, dynamic> json) {
    final premiere = _liste(json['attachments']).firstOrNull ?? const <String, dynamic>{};
    final document = json['document'] is Map
        ? Map<String, dynamic>.from(json['document'] as Map)
        : const <String, dynamic>{};
    final url =
        _texte(json['attachment_url']) ?? _texte(premiere['url']) ?? _texte(document['url']);
    final idDocument = _idPositif(
      json['document_id'] ?? document['id'] ?? premiere['document_id'] ?? premiere['id'],
    );
    if (url == null && idDocument == null) return null;
    return PieceJointeRequete(
      url: url,
      nom: _texte(json['attachment_name']) ?? _texte(premiere['name']) ?? _texte(document['name']),
      idDocument: idDocument,
      idCommentaire: _entier(json['id']),
    );
  }
}

// Étapes de suivi d'une requête (GET /requests/{id} › cycle).
class CycleRequete {
  const CycleRequete({required this.estOuverte, required this.statut, this.agent, this.traiteeLe});

  final bool estOuverte;
  final String statut;
  final PersonneRequete? agent;
  final DateTime? traiteeLe;

  factory CycleRequete.depuisJson(Map<String, dynamic> json) => CycleRequete(
    estOuverte: json['is_open'] == true,
    statut: (json['status'] as String? ?? '').toLowerCase(),
    agent: json['assigned_agent'] is Map
        ? PersonneRequete.depuisJson(Map<String, dynamic>.from(json['assigned_agent'] as Map))
        : null,
    traiteeLe: _date(json['treated_at']),
  );
}

// Note donnée par l'auteur à une requête traitée.
class NotationRequete {
  const NotationRequete({required this.note, this.commentaire});

  final int note;
  final String? commentaire;
}

// Requête de support, de la liste ou du détail (le détail ajoute le cycle et la résolution).
class RequeteSupport {
  const RequeteSupport({
    required this.id,
    required this.numero,
    required this.sujet,
    required this.description,
    required this.statut,
    required this.auteur,
    this.type,
    this.priorite,
    this.libellePriorite,
    this.creeLe,
    this.majLe,
    this.destinataires,
    this.agent,
    this.assigneeAMoi,
    this.idProjet,
    this.nomProjet,
    this.idOffre,
    this.source,
    this.corpsEmail,
    this.piecesJointes = const [],
    this.nombreMessages,
    this.nonLus = 0,
    this.cycle,
    this.noteResolution,
    this.notation,
  });

  final int id;
  final String numero;
  final String sujet;

  // Description en texte simple (l'API envoie du HTML).
  final String description;

  // pending, approved, rejected, cancelled, treated.
  final String statut;
  final PersonneRequete auteur;
  final String? type;

  // Code de la priorité et son libellé quand l'API le donne.
  final String? priorite;
  final String? libellePriorite;
  final DateTime? creeLe;
  final DateTime? majLe;

  // null quand l'API n'envoie pas la liste (ancienne réponse).
  final List<PersonneRequete>? destinataires;
  final PersonneRequete? agent;

  // Vrai : la requête est au nom du compte connecté (renvoyé par le serveur).
  final bool? assigneeAMoi;
  final int? idProjet;
  final String? nomProjet;

  // Offre d'un domaine de capacités sur laquelle porte la demande (Mes demandes).
  final int? idOffre;

  // Absent pour une requête native, « cnxone » pour un ticket escaladé par CNXONE.
  final String? source;

  // Lettre formelle envoyée par le cabinet.
  final String? corpsEmail;
  final List<PieceJointeRequete> piecesJointes;
  final int? nombreMessages;
  final int nonLus;
  final CycleRequete? cycle;
  final String? noteResolution;
  final NotationRequete? notation;

  bool get estCnxOne => source == 'cnxone';

  factory RequeteSupport.depuisJson(Map<String, dynamic> json) {
    final createur = json['creator'];
    final agent = json['assigned_agent'];
    final type = json['support_type'];
    final projet = json['project'];
    final note = json['rating'];
    final idCreateur = _entier(json['creator_id']);

    // Auteur supprimé depuis, ou demandeur sans compte (« Parler à un expert », CNXONE).
    final PersonneRequete auteur;
    if (createur is Map) {
      auteur = PersonneRequete.depuisJson(Map<String, dynamic>.from(createur));
    } else {
      final nomDemandeur = [
        _texte(json['submitter_first_name']),
        _texte(json['submitter_last_name']),
      ].whereType<String>().join(' ');
      auteur = PersonneRequete(
        id: idCreateur,
        nom: idCreateur != null
            ? 'Utilisateur supprimé'
            : (_texte(json['requester_name']) ??
                  (nomDemandeur.isNotEmpty
                      ? nomDemandeur
                      : _texte(json['submitter_email']) ?? 'Visiteur')),
      );
    }

    return RequeteSupport(
      id: _entier(json['id']) ?? 0,
      numero: _texte(json['ticket_number']) ?? '',
      sujet: _texte(json['subject']) ?? '',
      description: texteSansHtml(json['description'] as String? ?? ''),
      statut: (json['status'] as String? ?? '').toLowerCase(),
      auteur: auteur,
      type: type is Map ? _texte(type['label']) : _texte(json['type']),
      priorite: _texte(json['priority']),
      libellePriorite: _texte(json['priority_label']),
      creeLe: _date(json['created_at']),
      majLe: _date(json['updated_at']),
      destinataires: json['recipients'] is List
          ? _liste(json['recipients']).map(PersonneRequete.depuisJson).toList()
          : null,
      agent: agent is Map ? PersonneRequete.depuisJson(Map<String, dynamic>.from(agent)) : null,
      assigneeAMoi: json['assigned_to_me'] is bool ? json['assigned_to_me'] as bool : null,
      idProjet: projet is Map ? _entier(projet['id']) : _entier(json['project_id']),
      idOffre:
          _entier(json['capability_domain_offer_id']) ??
          (json['capability_domain_offer'] is Map
              ? _entier(json['capability_domain_offer']['id'])
              : null),
      nomProjet: projet is Map ? _texte(projet['name']) : null,
      source: _texte(json['source']),
      corpsEmail: _texte(json['email_body']),
      piecesJointes: PieceJointeRequete.depuisRequete(json),
      nombreMessages: _entier(json['comments_count']),
      nonLus: _entier(json['unread_comments_count']) ?? 0,
      cycle: json['cycle'] is Map
          ? CycleRequete.depuisJson(Map<String, dynamic>.from(json['cycle'] as Map))
          : null,
      noteResolution: _texte(json['resolution_note']),
      notation: note is Map && _entier(note['score']) != null
          ? NotationRequete(note: _entier(note['score'])!, commentaire: _texte(note['comment']))
          : null,
    );
  }
}

// Message de la conversation d'une requête.
class CommentaireRequete {
  const CommentaireRequete({
    required this.id,
    required this.texte,
    required this.nomAuteur,
    this.idAuteur,
    this.date,
    this.pieceJointe,
  });

  final int id;
  final String texte;
  final String nomAuteur;
  final int? idAuteur;
  final DateTime? date;
  final PieceJointeRequete? pieceJointe;

  // L'auteur arrive en objet ou, sur d'anciennes réponses, en simple nom.
  factory CommentaireRequete.depuisJson(Map<String, dynamic> json) {
    final auteur = json['author'] is Map ? json['author'] as Map : const {};
    final utilisateur = json['user'] is Map ? json['user'] as Map : const {};
    return CommentaireRequete(
      id: _entier(json['id']) ?? 0,
      texte: texteSansHtml(json['description'] as String? ?? ''),
      nomAuteur:
          _texte(auteur['name']) ??
          _texte(json['author_name']) ??
          _texte(utilisateur['full_name']) ??
          _texte(utilisateur['name']) ??
          'Équipe CNX Link',
      idAuteur: _idPositif(
        auteur['id'] ?? json['author_id'] ?? utilisateur['id'] ?? json['user_id'],
      ),
      date: _date(json['created_at']),
      pieceJointe: PieceJointeRequete.depuisCommentaire(json),
    );
  }
}

// Type de requête du catalogue (deuxième niveau).
class TypeSupport {
  const TypeSupport({
    required this.id,
    required this.code,
    required this.libelle,
    required this.actif,
    this.ordre,
    this.idPlateforme,
    this.idDomaine,
  });

  final int id;
  final String code;
  final String libelle;
  final bool actif;
  final int? ordre;

  // Type rattaché à une plateforme ou à un domaine de capacités (catalogue de support).
  final int? idPlateforme;
  final int? idDomaine;

  factory TypeSupport.depuisJson(Map<String, dynamic> json) => TypeSupport(
    id: _entier(json['id']) ?? 0,
    code: json['code'] as String? ?? '',
    libelle: json['label'] as String? ?? '',
    actif: json['is_active'] != false && json['is_active'] != 0,
    ordre: _entier(json['display_order']),
    idPlateforme: _entier(json['cnx_platform_id']),
    idDomaine: _entier(json['capability_domain_id']),
  );
}

// Catégorie du catalogue de support (premier niveau) : domaines, plateformes ou catégories créées.
class CategorieSupport {
  const CategorieSupport({
    required this.id,
    required this.code,
    required this.libelle,
    required this.source,
    required this.actif,
    required this.types,
  });

  final int id;
  final String code;
  final String libelle;

  // custom, capability_domain ou cnx_platform.
  final String source;
  final bool actif;
  final List<TypeSupport> types;

  factory CategorieSupport.depuisJson(Map<String, dynamic> json) => CategorieSupport(
    id: _entier(json['id']) ?? 0,
    code: json['code'] as String? ?? '',
    libelle: json['label'] as String? ?? '',
    source: json['source'] as String? ?? 'custom',
    actif: json['is_active'] != false && json['is_active'] != 0,
    types: _liste(json['types']).map(TypeSupport.depuisJson).toList(),
  );

  CategorieSupport avecTypes(List<TypeSupport> types) => CategorieSupport(
    id: id,
    code: code,
    libelle: libelle,
    source: source,
    actif: actif,
    types: types,
  );
}

// Priorité proposée à la création : le code est envoyé, le libellé affiché.
class PrioriteRequete {
  const PrioriteRequete({required this.code, required this.libelle});

  final String code;
  final String libelle;
}

// Cible d'une demande venue de Mes demandes : le type de requête correspondant est imposé.
class CibleRequete {
  const CibleRequete({this.idPlateforme, this.idDomaine, this.nom, this.code});

  final int? idPlateforme;
  final int? idDomaine;
  final String? nom;
  final String? code;
}

// Nouvelle requête pré-remplie (demande d'accès, d'offre, d'engagement, de support),
// comme le tiroir du site web.
class PreRemplissageRequete {
  const PreRemplissageRequete({
    this.sujet,
    this.type,
    this.priorite,
    this.description,
    this.idOffre,
    this.idDomaine,
    this.cible,
  });

  final String? sujet;

  // Libellé d'un type du catalogue, retrouvé à l'ouverture.
  final String? type;

  // Libellé ou code d'une priorité.
  final String? priorite;
  final String? description;

  // Offre et domaine de capacités auxquels lier la requête.
  final int? idOffre;
  final int? idDomaine;
  final CibleRequete? cible;
}
