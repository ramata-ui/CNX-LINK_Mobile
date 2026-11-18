import '../../noyau/configuration/environnement.dart';

// Catalogue de Mes demandes, lu comme l'accueil client du site web
// (fonctionnalites/capacites) : domaines de capacités et leurs offres
// (GET /capability-domains), plateformes digitales (GET /cnx-platforms).

int? _entier(Object? valeur) => valeur is int ? valeur : int.tryParse('${valeur ?? ''}');

String _texte(Object? valeur) => valeur is String ? valeur.trim() : '';

String? _url(Object? chemin) =>
    chemin is String && chemin.trim().isNotEmpty ? Environnement.urlFichier(chemin.trim()) : null;

List<Map<String, dynamic>> _liste(Object? valeur) => valeur is List
    ? [
        for (final e in valeur)
          if (e is Map) Map<String, dynamic>.from(e),
      ]
    : const [];

class OffreCapacite {
  const OffreCapacite({
    required this.id,
    required this.libelle,
    required this.description,
    required this.disponible,
  });

  final int id;
  final String libelle;
  final String description;

  // « actif » côté administration, affiché « Disponible » au client.
  final bool disponible;

  factory OffreCapacite.depuisJson(Map<String, dynamic> json) => OffreCapacite(
    id: _entier(json['id']) ?? 0,
    libelle: _texte(json['label']),
    description: _texte(json['description']),
    disponible: json['status'] != 'inactif',
  );
}

class DomaineCapacite {
  const DomaineCapacite({
    required this.id,
    required this.code,
    required this.nom,
    required this.sousTitre,
    required this.description,
    required this.icone,
    required this.urlImageIcone,
    required this.couleur,
    required this.nomReferent,
    required this.idsPlateformes,
    required this.offres,
    required this.nombreProjets,
    required this.nombreRequetes,
    required this.ordre,
  });

  final int id;

  // Valeur project_type correspondante (EXO_GO…), pour compter les affaires du domaine.
  final String code;
  final String nom;
  final String sousTitre;
  final String description;

  // Nom d'icône de la palette du site web, remplacé par l'image envoyée s'il y en a une.
  final String icone;
  final String? urlImageIcone;
  final String couleur;
  final String nomReferent;
  final List<int> idsPlateformes;
  final List<OffreCapacite> offres;
  final int nombreProjets;
  final int nombreRequetes;
  final int ordre;

  // Engagé dès qu'un vrai projet existe sur le domaine, jamais d'après une demande.
  bool get estEngage => nombreProjets > 0;

  factory DomaineCapacite.depuisJson(Map<String, dynamic> json) {
    final referent = json['referent'];
    final longue = _texte(json['long_description']);
    return DomaineCapacite(
      id: _entier(json['id']) ?? 0,
      code: _texte(json['code']),
      nom: _texte(json['name']),
      sousTitre: _texte(json['subtitle']),
      description: longue.isNotEmpty ? longue : _texte(json['description']),
      icone: _texte(json['icon']),
      urlImageIcone: _url(json['icon_image_path']),
      couleur: _texte(json['accent_color']),
      nomReferent: referent is Map ? _texte(referent['full_name']) : '',
      idsPlateformes: [
        for (final id in (json['platform_ids'] is List ? json['platform_ids'] as List : const []))
          ?_entier(id),
      ],
      offres: _liste(json['offers']).map(OffreCapacite.depuisJson).toList(),
      nombreProjets: _entier(json['projects_count']) ?? 0,
      nombreRequetes: _entier(json['requests_count']) ?? 0,
      ordre: _entier(json['display_order']) ?? 0,
    );
  }
}

class PlateformeCnx {
  const PlateformeCnx({
    required this.id,
    required this.nom,
    required this.accroche,
    required this.description,
    required this.abreviation,
    required this.etiquettes,
    required this.estSombre,
    required this.aUnAccesNatif,
    required this.ordre,
  });

  final int id;
  final String nom;
  final String accroche;

  // HTML de l'éditeur.
  final String description;
  final String abreviation;
  final List<String> etiquettes;
  final bool estSombre;

  // CNX ONE : accès réel géré depuis la fiche utilisateur, ouverture par portail unique.
  final bool aUnAccesNatif;
  final int ordre;

  factory PlateformeCnx.depuisJson(Map<String, dynamic> json) => PlateformeCnx(
    id: _entier(json['id']) ?? 0,
    nom: _texte(json['name']),
    accroche: _texte(json['tagline']),
    description: _texte(json['description']),
    abreviation: _texte(json['description_abbreviation']),
    etiquettes: [
      for (final e in (json['tags'] is List ? json['tags'] as List : const []))
        if (e is String && e.trim().isNotEmpty) e.trim(),
    ],
    estSombre: json['dark'] == true || json['dark'] == 1,
    aUnAccesNatif: json['has_real_access_check'] == true || json['has_real_access_check'] == 1,
    ordre: _entier(json['display_order']) ?? 0,
  );
}

class CatalogueCapacites {
  const CatalogueCapacites({
    required this.domaines,
    required this.plateformes,
    required this.idsOffresEnCours,
  });

  final List<DomaineCapacite> domaines;
  final List<PlateformeCnx> plateformes;

  // Offres où le compte a déjà une requête active.
  final Set<int> idsOffresEnCours;
}

// Accès du compte à CNX ONE et ses entreprises (GET /users/me).
class EtatCnxOne {
  const EtatCnxOne({required this.actif, required this.entreprises});

  final bool actif;
  final List<({int id, String nom})> entreprises;

  factory EtatCnxOne.depuisJson(Object? reponse) {
    final enveloppe = reponse is Map ? reponse : const {};
    final profil = enveloppe['data'] is Map
        ? Map<String, dynamic>.from(enveloppe['data'] as Map)
        : const <String, dynamic>{};
    final entreprises = <int, String>{};
    for (final e in [
      if (profil['enterprise'] is Map) Map<String, dynamic>.from(profil['enterprise'] as Map),
      ..._liste(profil['secondary_enterprises']),
    ]) {
      final id = _entier(e['id']);
      if (id != null) entreprises[id] = _texte(e['name']);
    }
    return EtatCnxOne(
      actif:
          enveloppe['status'] == 'success' &&
          (profil['cnxone_access_enabled'] == true || profil['cnxone_access_enabled'] == 1),
      entreprises: [for (final e in entreprises.entries) (id: e.key, nom: e.value)],
    );
  }
}
