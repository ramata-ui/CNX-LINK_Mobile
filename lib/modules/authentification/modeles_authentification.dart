import '../../noyau/session/utilisateur.dart';

// Réponse de POST /login : soit la session est ouverte, soit un code de double authentification est demandé.
sealed class ResultatConnexion {
  const ResultatConnexion();
}

final class ConnexionReussie extends ResultatConnexion {
  const ConnexionReussie({required this.jeton, required this.jetonRenouvellement, required this.utilisateur});

  final String jeton;
  final String jetonRenouvellement;
  final Utilisateur utilisateur;
}

// Compte avec double authentification : le jeton temporaire (valable 5 minutes)
// est renvoyé avec le code à POST /login/two-factor-challenge.
final class DoubleAuthentificationRequise extends ResultatConnexion {
  const DoubleAuthentificationRequise(this.jetonTemporaire);

  final String jetonTemporaire;
}

// Type d'organisation proposé dans la demande d'accès (GET /organization-types).
class TypeOrganisation {
  const TypeOrganisation({required this.id, required this.titre, this.code});

  final int id;
  final String titre;
  final String? code;

  // Un individu n'a pas d'organisation : le champ « Organisation » est alors masqué.
  bool get estIndividu => code?.toUpperCase() == 'INDIVIDU';

  factory TypeOrganisation.depuisJson(Map<String, dynamic> json) => TypeOrganisation(
        id: json['id'] as int,
        titre: json['title'] as String? ?? '',
        code: json['code'] as String?,
      );
}

// Champs envoyés à POST /access-requests, mêmes noms que le formulaire du site web.
class DemandeAcces {
  const DemandeAcces({
    required this.prenom,
    required this.nom,
    required this.telephone,
    required this.email,
    required this.domaineActivite,
    this.organisation,
    this.idTypeOrganisation,
    this.poste,
    this.pays,
  });

  final String prenom;
  final String nom;
  final String telephone;
  final String email;
  final String domaineActivite;
  final String? organisation;
  final int? idTypeOrganisation;
  final String? poste;
  final String? pays;

  Map<String, dynamic> versJson() => {
        'first_name': prenom,
        'last_name': nom,
        'phone': telephone,
        'email': email,
        'business_domain': domaineActivite,
        'organization_name': organisation,
        'organization_type_id': idTypeOrganisation,
        'moderator': poste,
        'country': pays,
      };
}
