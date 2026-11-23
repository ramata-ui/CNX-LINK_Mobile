import 'dart:convert';

import '../../noyau/configuration/environnement.dart';

// Annonces du fil (GET /events), lues comme sur le site web
// (fonctionnalites/annonces/utilitaires/conversion.ts).

int? _entier(Object? valeur) => valeur is int ? valeur : int.tryParse('${valeur ?? ''}');

DateTime? _date(Object? valeur) => valeur is String ? DateTime.tryParse(valeur)?.toLocal() : null;

String? _texte(Object? valeur) =>
    valeur is String && valeur.trim().isNotEmpty ? valeur.trim() : null;

bool _estVrai(Object? valeur) =>
    valeur == true || valeur == 1 || valeur?.toString().toLowerCase() == 'true' || valeur == '1';

// Préfixe technique ajouté au nom d'un fichier déposé (« 1730000000_contrat.pdf »).
final _prefixeTechnique = RegExp(r'^\d{10,13}[_-](?=.)');

String _finDeChemin(String chemin) {
  final nom = chemin.split('?').first.split('/').last;
  try {
    return Uri.decodeComponent(nom);
  } on ArgumentError {
    return nom;
  }
}

String _nettoyer(String nom) {
  final nettoye = nom.trim().replaceFirst(_prefixeTechnique, '');
  return nettoye.isEmpty ? nom.trim() : nettoye;
}

// Adresse complète d'un fichier du stockage (avec ou sans préfixe « storage/»).
String urlFichierAnnonce(String chemin) => Environnement.urlFichier(chemin);

class PersonneAnnonce {
  const PersonneAnnonce({required this.nom, this.photo});

  final String nom;
  final String? photo;

  static PersonneAnnonce? depuisJson(Object? json) {
    if (json is! Map) return null;
    final photo = _texte(json['profile_photo_url']) ?? _texte(json['profile_photo_path']);
    return PersonneAnnonce(
      nom: _texte(json['full_name']) ?? 'Auteur inconnu',
      photo: photo == null ? null : urlFichierAnnonce(photo),
    );
  }
}

// Pièce jointe : un objet { id, name, path, url } depuis octobre 2026, un simple chemin avant.
class PieceJointeAnnonce {
  const PieceJointeAnnonce({required this.nom, required this.chemin, this.id});

  final String nom;
  final String chemin;
  final int? id;

  // Routes à essayer, comme le site web : le document par son id, puis le fichier stocké.
  List<String> get adresses => [
    if (id != null) '/documents/$id/download',
    if (chemin.isNotEmpty) urlFichierAnnonce(chemin),
  ];

  static List<PieceJointeAnnonce> lire(Object? brut) {
    var liste = <Object?>[];
    if (brut is List) {
      liste = brut;
    } else if (brut is String && brut.trim().isNotEmpty) {
      try {
        final analyse = jsonDecode(brut);
        liste = analyse is List ? analyse : [brut];
      } on FormatException {
        liste = [brut];
      }
    }
    return [
      for (final entree in liste)
        if (entree is String && entree.isNotEmpty)
          PieceJointeAnnonce(nom: _nettoyer(_finDeChemin(entree)), chemin: entree)
        else if (entree is Map)
          ?_lireObjet(entree),
    ];
  }

  static PieceJointeAnnonce? _lireObjet(Map entree) {
    final chemin = _texte(entree['path']) ?? _texte(entree['url']) ?? '';
    final id = _entier(entree['id']);
    final idValide = id != null && id > 0 ? id : null;
    if (chemin.isEmpty && idValide == null) return null;
    final nom = _texte(entree['name']) ?? _finDeChemin(chemin);
    return PieceJointeAnnonce(
      nom: nom.isEmpty ? 'Document' : _nettoyer(nom),
      chemin: chemin,
      id: idValide,
    );
  }
}

enum TypeAnnonce {
  texte('Texte'),
  image('Image'),
  video('Vidéo');

  const TypeAnnonce(this.libelle);

  final String libelle;
}

class Annonce {
  const Annonce({
    required this.id,
    required this.titre,
    required this.contenu,
    required this.statut,
    this.creeLe,
    this.auteur,
    this.cheminMedia,
    this.typeMedia,
    this.cheminVignette,
    this.miseEnAvant = false,
    this.anciennete,
    this.piecesJointes = const [],
  });

  final int id;
  final String titre;

  // HTML produit par l'éditeur du site web.
  final String contenu;
  final String statut;
  final DateTime? creeLe;
  final PersonneAnnonce? auteur;
  final String? cheminMedia;
  final String? typeMedia;
  final String? cheminVignette;
  final bool miseEnAvant;

  // Ancienneté calculée par le serveur (« Cette semaine », « Ce mois-ci »…).
  final String? anciennete;
  final List<PieceJointeAnnonce> piecesJointes;

  bool get estVideo {
    if ((typeMedia ?? '').toLowerCase().contains('video')) return true;
    final chemin = cheminMedia?.split('?').first ?? '';
    final point = chemin.lastIndexOf('.');
    return point >= 0 &&
        const {
          'mp4',
          'm4v',
          'mov',
          'webm',
          'avi',
        }.contains(chemin.substring(point + 1).toLowerCase());
  }

  // Un avatar généré ou l'image par défaut ne comptent pas comme média.
  String? get urlMedia {
    final brut = cheminMedia;
    if (brut == null || brut.contains('ui-avatars.com') || brut == '/default.jpg') return null;
    return urlFichierAnnonce(brut);
  }

  String? get urlVignette => cheminVignette == null ? null : urlFichierAnnonce(cheminVignette!);

  TypeAnnonce get type => estVideo
      ? TypeAnnonce.video
      : cheminMedia != null
      ? TypeAnnonce.image
      : TypeAnnonce.texte;

  // Réactions et commentaires n'existent que sur une annonce publiée.
  bool get estPubliee {
    final normalise = statut.trim().toLowerCase();
    return normalise == 'publié' || normalise == 'published';
  }

  factory Annonce.depuisJson(Map<String, dynamic> json) => Annonce(
    id: _entier(json['id']) ?? 0,
    titre: _texte(json['title']) ?? '',
    contenu: json['content'] as String? ?? '',
    statut: _texte(json['status']) ?? _texte(json['statut']) ?? 'Publié',
    creeLe: _date(json['created_at']),
    auteur: PersonneAnnonce.depuisJson(json['creator']) ?? PersonneAnnonce.depuisJson(json['user']),
    cheminMedia: _texte(json['media_path']) ?? _texte(json['media_url']) ?? _texte(json['image']),
    typeMedia: _texte(json['media_type']),
    cheminVignette: _texte(json['thumbnail_path']),
    miseEnAvant: _estVrai(json['is_featured'] ?? json['featured']),
    anciennete: _texte(json['anciennete']),
    piecesJointes: PieceJointeAnnonce.lire(json['documents']),
  );
}

// Réaction brute : une ligne par personne et par émoji (GET /reactions/event/{id}).
class Reaction {
  const Reaction({required this.idUtilisateur, required this.emoji});

  final int idUtilisateur;
  final String emoji;

  factory Reaction.depuisJson(Map<String, dynamic> json) =>
      Reaction(idUtilisateur: _entier(json['user_id']) ?? 0, emoji: json['emoji'] as String? ?? '');
}

// Commentaire ou réponse (GET /events/{id}/comments). L'auteur n'est pas toujours joint.
class CommentaireAnnonce {
  const CommentaireAnnonce({
    required this.id,
    required this.idUtilisateur,
    required this.contenu,
    this.idParent,
    this.creeLe,
    this.auteur,
  });

  final int id;
  final int idUtilisateur;
  final int? idParent;
  final String contenu;
  final DateTime? creeLe;
  final PersonneAnnonce? auteur;

  factory CommentaireAnnonce.depuisJson(Map<String, dynamic> json) => CommentaireAnnonce(
    id: _entier(json['id']) ?? 0,
    idUtilisateur: _entier(json['user_id']) ?? 0,
    idParent: _entier(json['parent_id']),
    contenu: json['content'] as String? ?? '',
    creeLe: _date(json['created_at']),
    auteur: PersonneAnnonce.depuisJson(json['user']),
  );

  // Les réponses peuvent arriver imbriquées : la liste est mise à plat.
  static List<CommentaireAnnonce> aplatir(List<Map<String, dynamic>> bruts) => [
    for (final brut in bruts) ...[
      CommentaireAnnonce.depuisJson(brut),
      if (brut['replies'] is List)
        ...aplatir(
          (brut['replies'] as List).whereType<Map>().map(Map<String, dynamic>.from).toList(),
        ),
    ],
  ];
}
