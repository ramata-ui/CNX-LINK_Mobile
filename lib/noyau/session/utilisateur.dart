// Utilisateur connecté, tel que renvoyé par /login et GET /users/me.
// Seuls les champs utiles à l'application mobile sont gardés.
class Utilisateur {
  const Utilisateur({
    required this.id,
    required this.prenom,
    required this.nom,
    required this.email,
    this.telephone,
    this.photoUrl,
    this.statut,
    this.poste,
    this.domaineActivite,
    this.pays,
    this.roleEntreprise,
    this.entreprise,
    this.logoEntreprise,
    this.roles = const [],
    this.permissions = const [],
    this.roleEntrepriseFourni = false,
    this.idEntreprise,
    this.completionProfil,
  });

  final int id;
  final String prenom;
  final String nom;
  final String email;
  final String? telephone;
  final String? photoUrl;

  // Statut du compte côté CNX (client, prospect, partenaire…).
  final String? statut;

  // Champ « moderator » de l'API : poste ou fonction de la personne.
  final String? poste;
  final String? domaineActivite;
  final String? pays;

  // Rôle dans son entreprise (Manager, Collaborateur…), quand l'API le fournit.
  final String? roleEntreprise;
  final String? entreprise;

  // Logo de l'entreprise (chemin de stockage ou adresse complète), quand l'API le fournit.
  final String? logoEntreprise;
  final List<String> roles;

  // Droits utilisés pour afficher ou masquer des blocs (client.support, client.pipeline…).
  final List<String> permissions;

  // Vrai si l'API a envoyé le champ enterprise_role, même vide : signe du
  // nouveau modèle de droits détaillés (voir privileges.dart).
  final bool roleEntrepriseFourni;
  final int? idEntreprise;

  // Pourcentage de profil rempli, calculé par le serveur (null s'il ne l'envoie pas).
  final int? completionProfil;

  String get nomComplet => '$prenom $nom'.trim();

  // Libellé affiché sous le nom, dans le menu et le profil.
  String get libelleRole => roleEntreprise ?? poste ?? statut ?? '';

  bool aLaPermission(String permission) => permissions.contains(permission);

  factory Utilisateur.depuisJson(Map<String, dynamic> json) {
    final roleEntreprise = json['enterprise_role'];
    final entreprise = json['enterprise'];
    return Utilisateur(
      id: json['id'] as int,
      prenom: json['first_name'] as String? ?? '',
      nom: json['last_name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      telephone: json['phone'] as String?,
      photoUrl: json['profile_photo_url'] as String?,
      statut: json['status'] as String?,
      poste: _texteOuNul(json['moderator']),
      domaineActivite: _texteOuNul(json['business_domain']),
      pays: _texteOuNul(json['country']),
      roleEntreprise: roleEntreprise is Map ? roleEntreprise['name'] as String? : null,
      entreprise: entreprise is Map ? entreprise['name'] as String? : null,
      logoEntreprise: entreprise is Map ? _texteOuNul(entreprise['logo_url'] ?? entreprise['logo_path']) : null,
      roles: _listeTextes(json['roles']),
      permissions: _listeTextes(json['permissions']),
      roleEntrepriseFourni: json.containsKey('enterprise_role'),
      idEntreprise:
          (roleEntreprise is Map ? roleEntreprise['enterprise_id'] : null) as int? ??
          (entreprise is Map ? entreprise['id'] : null) as int? ??
          json['enterprise_id'] as int?,
      completionProfil: (json['profile_completion_percentage'] as num?)?.round(),
    );
  }

  static String? _texteOuNul(Object? valeur) => valeur is String && valeur.trim().isNotEmpty ? valeur : null;

  static List<String> _listeTextes(Object? valeur) => valeur is List ? valeur.map((e) => '$e').toList() : const [];
}
