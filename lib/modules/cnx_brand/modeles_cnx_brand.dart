import '../../noyau/configuration/environnement.dart';

// Données de CNX Brand, lues comme sur le site web (fonctionnalites/cnx-brand/types).

// Catégorie du catalogue (Flyers, Brochures…). Supprimée côté CNX, ses documents
// repassent « sans catégorie ».
class CategorieBrand {
  const CategorieBrand({required this.id, required this.nom});

  final int id;
  final String nom;

  factory CategorieBrand.depuisJson(Map<String, dynamic> json) =>
      CategorieBrand(id: (json['id'] as num).toInt(), nom: '${json['name'] ?? ''}'.trim());
}

// Nature d'un document, pour son icône et sa vignette.
enum NatureBrand { image, video, autre }

// Document de marque (flyer, brochure, visuel officiel CNX).
class DocumentBrand {
  const DocumentBrand({
    required this.id,
    required this.nom,
    this.description,
    this.categorie,
    this.extension = '',
    this.typeMime = '',
    this.taille = 0,
    this.adresse,
    this.miniature,
    this.auteur,
    this.enAvant = false,
  });

  final int id;

  // Libellé modifiable, pas forcément le nom du fichier d'origine.
  final String nom;
  final String? description;
  final CategorieBrand? categorie;
  final String extension;
  final String typeMime;
  final int taille;

  // Adresse publique du fichier : celle du serveur (stockage ou vidéo hébergée),
  // sinon le chemin de stockage résolu.
  final String? adresse;

  // Miniature choisie par l'équipe CNX : prime sur la vignette générée.
  final String? miniature;
  final String? auteur;
  final bool enAvant;

  NatureBrand get nature => typeMime.startsWith('image/')
      ? NatureBrand.image
      : typeMime.startsWith('video/')
      ? NatureBrand.video
      : NatureBrand.autre;

  bool get estPdf => extension.toLowerCase() == 'pdf' || typeMime == 'application/pdf';

  // Image à montrer sur la carte : la miniature, sinon l'image elle-même.
  // Un PDF ou une vidéo sans miniature affiche son icône.
  String? get vignette => miniature ?? (nature == NatureBrand.image ? adresse : null);

  // Nom du fichier enregistré : le libellé, complété de son extension s'il ne la porte pas.
  String get nomFichier {
    if (extension.isEmpty) return nom;
    final suffixe = '.${extension.toLowerCase()}';
    return nom.toLowerCase().endsWith(suffixe) ? nom : '$nom$suffixe';
  }

  factory DocumentBrand.depuisJson(Map<String, dynamic> json) {
    final categorie = json['category'];
    final auteur = json['uploader'];
    final url = _texte(json['url']);
    final chemin = _texte(json['storage_path']);
    final miniature = _texte(json['thumbnail_url']);
    return DocumentBrand(
      id: (json['id'] as num).toInt(),
      nom: _texte(json['name']) ?? _texte(json['original_filename']) ?? 'Document',
      description: _texte(json['description']),
      categorie: categorie is Map
          ? CategorieBrand.depuisJson(Map<String, dynamic>.from(categorie))
          : null,
      extension: (_texte(json['extension']) ?? '').replaceFirst('.', ''),
      typeMime: (_texte(json['mime_type']) ?? '').toLowerCase(),
      taille: (json['size_bytes'] as num?)?.toInt() ?? 0,
      adresse: url != null
          ? Environnement.urlFichier(url)
          : (chemin != null ? Environnement.urlFichier(chemin) : null),
      miniature: miniature != null ? Environnement.urlFichier(miniature) : null,
      auteur: auteur is Map ? _texte(auteur['full_name']) : null,
      enAvant: json['is_featured'] == true || json['is_featured'] == 1,
    );
  }

  static String? _texte(Object? valeur) {
    final texte = valeur?.toString().trim() ?? '';
    return texte.isEmpty ? null : texte;
  }
}

// Une page de GET /cnx-brand-assets (paginateur Laravel).
class PageBrand {
  const PageBrand({required this.documents, required this.derniere, required this.total});

  final List<DocumentBrand> documents;
  final int derniere;
  final int total;
}

// Taille en o, Ko ou Mo, comme le site web.
String tailleBrand(int octets) {
  if (octets < 1024) return '$octets o';
  if (octets < 1024 * 1024) return '${(octets / 1024).toStringAsFixed(0)} Ko';
  return '${(octets / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} Mo';
}
