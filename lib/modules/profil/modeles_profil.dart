import '../../noyau/session/utilisateur.dart';

// Données du profil, reprises du site web (fonctionnalites/profil,
// securite-compte, changement-email, roles-permissions/mon-equipe).

int? _entier(Object? valeur) => valeur is int ? valeur : int.tryParse('${valeur ?? ''}');

Map _carte(Object? corps) {
  if (corps is! Map) return const {};
  return corps['data'] is Map ? corps['data'] as Map : corps;
}

// Champs du formulaire « Mes informations ».
class ValeursProfil {
  const ValeursProfil({
    required this.prenom,
    required this.nom,
    required this.organisation,
    required this.expertise,
    required this.pays,
    required this.fonction,
    required this.telephone,
    required this.description,
  });

  final String prenom;
  final String nom;

  // Toujours grisée sur le site : non modifiable depuis le profil.
  final String organisation;
  final String expertise;
  final String pays;

  // « Modérateur/Fonction » : le poste, pas le rôle de sécurité.
  final String fonction;
  final String telephone;
  final String description;

  // Fonction vide (ou recopiée du statut) : le statut du compte, comme le site.
  factory ValeursProfil.de(Utilisateur u) => ValeursProfil(
        prenom: u.prenom,
        nom: u.nom,
        organisation: u.organisation,
        expertise: u.domaineActivite ?? '',
        pays: u.pays ?? '',
        fonction: u.poste != null && u.poste != u.statut ? u.poste! : (u.statut ?? ''),
        telephone: u.telephone ?? '',
        description: u.description ?? '',
      );

  bool differeDe(ValeursProfil autre) =>
      prenom != autre.prenom ||
      nom != autre.nom ||
      expertise != autre.expertise ||
      pays != autre.pays ||
      fonction != autre.fonction ||
      telephone != autre.telephone ||
      description != autre.description;
}

// Libellés des champs de la complétion, comme le site web.
const libellesChampsCompletion = {
  'profile_photo_path': 'Photo de profil',
  'phone': 'Téléphone',
  'description': 'Description',
  'country': 'Pays',
  'organization_name': 'Organisation',
};

class DemandeChangementEmail {
  const DemandeChangementEmail({required this.nouvelEmail, required this.statut, this.creeLe});

  final String nouvelEmail;
  final String statut;
  final DateTime? creeLe;

  bool get enAttente => statut == 'pending';

  factory DemandeChangementEmail.depuisJson(Map<String, dynamic> json) => DemandeChangementEmail(
        nouvelEmail: json['new_email'] as String? ?? '',
        statut: json['status'] as String? ?? 'pending',
        creeLe: DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal(),
      );
}

class StatutDoubleAuthentification {
  const StatutDoubleAuthentification({required this.activee, required this.enAttenteConfirmation});

  final bool activee;

  // Activation commencée mais code jamais confirmé.
  final bool enAttenteConfirmation;

  factory StatutDoubleAuthentification.depuisJson(Object? corps) {
    final json = _carte(corps);
    return StatutDoubleAuthentification(
      activee: json['enabled'] == true,
      enAttenteConfirmation: json['pending_confirmation'] == true,
    );
  }
}

// Clé secrète à saisir dans l'application d'authentification (le QR code du
// site est une image SVG ; sur le téléphone, la clé se copie ou se saisit).
class ConfigurationDoubleAuthentification {
  const ConfigurationDoubleAuthentification({required this.cleSecrete});

  final String cleSecrete;

  factory ConfigurationDoubleAuthentification.depuisJson(Object? corps) =>
      ConfigurationDoubleAuthentification(cleSecrete: '${_carte(corps)['secret_key'] ?? ''}');
}

List<String> lireCodesRecuperation(Object? corps) {
  final codes = _carte(corps)['recovery_codes'];
  return codes is List ? codes.map((c) => '$c').toList() : const [];
}

class RoleEquipe {
  const RoleEquipe({required this.id, required this.nom});

  final int id;
  final String nom;

  factory RoleEquipe.depuisJson(Map<String, dynamic> json) => RoleEquipe(id: _entier(json['id']) ?? 0, nom: json['name'] as String? ?? '');
}

class MembreEquipe {
  const MembreEquipe({required this.id, required this.nom, required this.email, this.role, this.idRole});

  final int id;
  final String nom;
  final String email;

  // Nom du rôle actuel, et le rôle de l'entreprise qui porte ce nom (null si aucun).
  final String? role;
  final int? idRole;

  factory MembreEquipe.depuisJson(Map<String, dynamic> json) => MembreEquipe(
        id: _entier(json['id']) ?? 0,
        nom: json['full_name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        role: json['role'] as String?,
        idRole: _entier(json['role_id']),
      );
}
