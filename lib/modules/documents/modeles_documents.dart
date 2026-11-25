// Espaces documentaires du client, lus sur GET /my-document-spaces/nodes,
// comme le module Documents du site web (fonctionnalites/mediatheque).

// Préfixe technique ajouté au nom d'un fichier déposé (« 1730000000_contrat.pdf »).
final _prefixeTechnique = RegExp(r'^\d{10,13}[_-](?=.)');

String nettoyerNomDocument(String? nom) {
  final valeur = (nom ?? '').trim();
  final nettoye = valeur.replaceFirst(_prefixeTechnique, '');
  return nettoye.isEmpty ? valeur : nettoye;
}

int? _entier(Object? valeur) => valeur is int ? valeur : int.tryParse('${valeur ?? ''}');

// Dossier de l'arbre : un module, un élément du pipeline, une phase, un sprint…
class DossierEspace {
  const DossierEspace({required this.cle, required this.libelle, required this.nombre});

  final String cle;
  final String libelle;

  // Nombre de documents compté par le serveur.
  final int nombre;

  factory DossierEspace.depuisJson(Map<String, dynamic> json) => DossierEspace(
    cle: json['key'] as String? ?? '',
    libelle: json['label'] as String? ?? '',
    nombre: _entier(json['count']) ?? 0,
  );
}

class DocumentEspace {
  const DocumentEspace({
    required this.id,
    required this.nom,
    this.extension,
    this.taille,
    this.idCategorie,
    this.libelleCategorie,
    this.codeType,
    this.epingle = false,
    this.libelleSource,
    this.envoyePar,
    this.envoyeLe,
    this.ordre,
    this.origine = '',
  });

  final int id;
  final String nom;
  final String? extension;
  final int? taille;
  final int? idCategorie;
  final String? libelleCategorie;

  // Rubrique du projet (contrat, charte…), pour la famille du document.
  final String? codeType;

  // Pièce jointe d'un échange épinglée par le cabinet (sinon : déposé).
  final bool epingle;
  final String? libelleSource;
  final String? envoyePar;
  final DateTime? envoyeLe;

  // Ordre choisi par le cabinet ; null : jamais réordonné.
  final int? ordre;

  // D'où vient le document dans un élément : « Documents du projet », « Phase 1 › Sprint 2 »…
  final String origine;

  // Nom avec son format (« Contrat » + pdf → « Contrat.pdf »).
  String get nomComplet {
    final ext = extension;
    if (ext == null || ext.isEmpty || nom.toLowerCase().endsWith('.${ext.toLowerCase()}')) {
      return nom;
    }
    return '$nom.$ext';
  }

  String get extensionFichier {
    if (extension != null && extension!.isNotEmpty) return extension!.toLowerCase();
    final point = nom.lastIndexOf('.');
    return point < 0 ? '' : nom.substring(point + 1).toLowerCase();
  }

  DocumentEspace avecOrigine(String valeur) => DocumentEspace(
    id: id,
    nom: nom,
    extension: extension,
    taille: taille,
    idCategorie: idCategorie,
    libelleCategorie: libelleCategorie,
    codeType: codeType,
    epingle: epingle,
    libelleSource: libelleSource,
    envoyePar: envoyePar,
    envoyeLe: envoyeLe,
    ordre: ordre,
    origine: valeur,
  );

  factory DocumentEspace.depuisJson(Map<String, dynamic> json) {
    final categorie = json['category'];
    final source = json['source'];
    final auteur = json['sent_by'];
    final idCategorie =
        _entier(json['category_id']) ?? (categorie is Map ? _entier(categorie['id']) : null);
    return DocumentEspace(
      id: _entier(json['id']) ?? 0,
      nom: nettoyerNomDocument(json['name'] as String?),
      extension: json['extension'] as String?,
      taille: _entier(json['size_bytes']) ?? _entier(json['size']),
      idCategorie: idCategorie != null && idCategorie > 0 ? idCategorie : null,
      libelleCategorie: categorie is Map ? categorie['label'] as String? : null,
      codeType: json['document_type_code'] as String?,
      epingle: json['entry'] == 'pinned',
      libelleSource: source is Map ? source['label'] as String? : null,
      envoyePar: auteur is Map ? auteur['full_name'] as String? : null,
      envoyeLe: DateTime.tryParse(json['sent_at'] as String? ?? '')?.toLocal(),
      ordre: _entier(json['display_order']),
    );
  }
}

// Même tri que le serveur : ordre choisi, les jamais réordonnés après, puis du plus récent au plus ancien.
int comparerDocuments(DocumentEspace a, DocumentEspace b) {
  if (a.ordre != null && b.ordre != null && a.ordre != b.ordre) return a.ordre!.compareTo(b.ordre!);
  if (a.ordre != null && b.ordre == null) return -1;
  if (a.ordre == null && b.ordre != null) return 1;
  return (b.envoyeLe ?? DateTime(0)).compareTo(a.envoyeLe ?? DateTime(0));
}

// Contenu d'un nœud de l'arbre.
class NoeudEspace {
  const NoeudEspace({this.libelle, this.dossiers = const [], this.documents = const []});

  static const vide = NoeudEspace();

  final String? libelle;
  final List<DossierEspace> dossiers;
  final List<DocumentEspace> documents;

  factory NoeudEspace.depuisJson(Object? corps) {
    final exterieur = corps is Map ? corps : const {};
    final donnees = exterieur['data'] is Map ? exterieur['data'] as Map : exterieur;
    List<Map<String, dynamic>> liste(Object? brute) =>
        brute is List ? brute.whereType<Map>().map(Map<String, dynamic>.from).toList() : const [];
    final noeud = donnees['node'];
    return NoeudEspace(
      libelle: noeud is Map ? noeud['label'] as String? : null,
      dossiers: liste(donnees['folders']).map(DossierEspace.depuisJson).toList(),
      documents: liste(donnees['documents']).map(DocumentEspace.depuisJson).toList(),
    );
  }
}

class CategorieDocument {
  const CategorieDocument({required this.id, required this.libelle});

  final int id;
  final String libelle;

  factory CategorieDocument.depuisJson(Map<String, dynamic> json) =>
      CategorieDocument(id: _entier(json['id']) ?? 0, libelle: json['label'] as String? ?? '');
}

// Documents d'un élément rangés par catégorie ; « Sans catégorie » en dernier.
class GroupeCategorie {
  const GroupeCategorie({
    required this.cle,
    required this.idCategorie,
    required this.libelle,
    required this.documents,
  });

  final String cle;
  final int? idCategorie;
  final String libelle;
  final List<DocumentEspace> documents;
}
