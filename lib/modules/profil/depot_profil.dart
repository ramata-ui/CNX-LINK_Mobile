import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/intercepteur_authentification.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fichiers/gestion_fichiers.dart';
import '../../noyau/fournisseurs_noyau.dart';
import 'modeles_profil.dart';

// Appels à l'API du profil, mêmes routes que le site web : profil, mot de passe,
// préférence e-mail, changement d'e-mail, double authentification et équipe.
class DepotProfil {
  const DepotProfil(this._dio);

  final Dio _dio;

  static Object? _donnees(Object? corps) => corps is Map && corps.containsKey('data') ? corps['data'] : corps;

  // POST /users/{id} en multipart, photo comprise. L'organisation ne part que pour
  // un compte sans entreprise réelle (organization_name, texte simple), comme sur le site.
  Future<Resultat<void>> modifierProfil(int id, ValeursProfil valeurs, {File? photo, required bool aUneEntreprise}) =>
      appelerApi(() async {
        final donnees = FormData.fromMap({
          '_method': 'POST',
          'first_name': valeurs.prenom,
          'last_name': valeurs.nom,
          'business_domain': valeurs.expertise,
          'country': valeurs.pays,
          'phone': valeurs.telephone,
          'description': valeurs.description,
          if (!aUneEntreprise) 'organization_name': valeurs.organisation.trim(),
          'moderator': valeurs.fonction,
        });
        if (photo != null) donnees.files.add(MapEntry('profile_photo_path', await versEnvoi(photo)));
        await _dio.post<dynamic>('/users/$id', data: donnees);
      });

  // PUT /change-password : route libre-service, qui vérifie l'ancien mot de passe.
  Future<Resultat<void>> changerMotDePasse({required String actuel, required String nouveau, required String confirmation}) =>
      appelerApi(() async {
        await _dio.put<dynamic>('/change-password', data: {
          'current_password': actuel,
          'password': nouveau,
          'password_confirmation': confirmation,
        });
      });

  // GET /preferences : sans préférence enregistrée, les e-mails sont activés.
  Future<Resultat<bool>> preferenceEmail() => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/preferences');
        final donnees = _donnees(reponse.data);
        final valeur = donnees is Map ? donnees['notif_mail'] : null;
        return valeur == null || valeur == true || valeur == 1;
      });

  Future<Resultat<void>> modifierPreferenceEmail(bool activer) => appelerApi(() async {
        await _dio.put<dynamic>('/preferences', data: {'notif_mail': activer});
      });

  // Demande de changement d'e-mail en attente du compte, ou null.
  Future<Resultat<DemandeChangementEmail?>> maDemandeEmail() => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/email-change-requests/mine');
        final donnees = _donnees(reponse.data);
        return donnees is Map ? DemandeChangementEmail.depuisJson(Map<String, dynamic>.from(donnees)) : null;
      });

  // Ici, un 401 veut dire « mot de passe actuel incorrect » : pas de renouvellement de session.
  Future<Resultat<void>> demanderChangementEmail({required String nouvelEmail, required String motDePasse}) async {
    final resultat = await appelerApi(() async {
      await _dio.post<dynamic>(
        '/email-change-requests',
        data: {'new_email': nouvelEmail, 'current_password': motDePasse},
        options: Options(extra: {cle401Metier: true}),
      );
    });
    return switch (resultat) {
      Echec(erreur: NonAutoriseException(:final message)) =>
        Echec(ValidationException(message == 'Session expirée, reconnectez-vous.' ? 'Mot de passe actuel incorrect.' : message)),
      _ => resultat,
    };
  }

  Future<Resultat<StatutDoubleAuthentification>> statutDoubleAuthentification() => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/two-factor-authentication');
        return StatutDoubleAuthentification.depuisJson(reponse.data);
      });

  // Le secret est régénéré à chaque appel : seulement au clic sur « Activer ».
  Future<Resultat<ConfigurationDoubleAuthentification>> demarrerDoubleAuthentification() => appelerApi(() async {
        final reponse = await _dio.post<dynamic>('/two-factor-authentication');
        return ConfigurationDoubleAuthentification.depuisJson(reponse.data);
      });

  // Activation commencée : reprend la même clé, sans la régénérer.
  Future<Resultat<ConfigurationDoubleAuthentification>> configurationEnCours() => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/two-factor-qr-code');
        return ConfigurationDoubleAuthentification.depuisJson(reponse.data);
      });

  // Les codes de récupération ne sont renvoyés qu'à la confirmation.
  Future<Resultat<List<String>>> confirmerDoubleAuthentification(String code) => appelerApi(() async {
        final reponse = await _dio.post<dynamic>('/confirmed-two-factor-authentication', data: {'code': code});
        return lireCodesRecuperation(reponse.data);
      });

  Future<Resultat<void>> desactiverDoubleAuthentification(String motDePasse) => appelerApi(() async {
        await _dio.delete<dynamic>('/two-factor-authentication', data: {'current_password': motDePasse});
      });

  Future<Resultat<List<String>>> codesRecuperation() => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/two-factor-recovery-codes');
        return lireCodesRecuperation(reponse.data);
      });

  // Remplace les huit codes : les anciens ne fonctionnent plus.
  Future<Resultat<List<String>>> regenererCodesRecuperation() => appelerApi(() async {
        final reponse = await _dio.post<dynamic>('/two-factor-recovery-codes');
        return lireCodesRecuperation(reponse.data);
      });

  // ----- Mon équipe (client.members.manage) -----

  Future<Resultat<List<RoleEquipe>>> rolesEquipe() => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/my-enterprise/roles');
        final liste = _donnees(reponse.data);
        return liste is List ? liste.whereType<Map>().map((r) => RoleEquipe.depuisJson(Map<String, dynamic>.from(r))).toList() : <RoleEquipe>[];
      });

  Future<Resultat<List<MembreEquipe>>> membresEquipe() => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/my-enterprise/members');
        final liste = _donnees(reponse.data);
        return liste is List ? liste.whereType<Map>().map((m) => MembreEquipe.depuisJson(Map<String, dynamic>.from(m))).toList() : <MembreEquipe>[];
      });

  Future<Resultat<void>> changerRoleMembre(int idMembre, int idRole) => appelerApi(() async {
        await _dio.put<dynamic>('/my-enterprise/members/$idMembre/role', data: {'role_id': idRole});
      });

  // Crée le compte du nouveau membre ; ses identifiants lui sont envoyés par e-mail.
  Future<Resultat<void>> inviterMembre({required String email, required String prenom, required String nom, int? idRole}) =>
      appelerApi(() async {
        await _dio.post<dynamic>('/my-enterprise/members/invite', data: {
          'email': email,
          'first_name': prenom,
          'last_name': nom,
          'role_id': ?idRole,
        });
      });
}

final depotProfilProvider = Provider<DepotProfil>((ref) => DepotProfil(ref.read(dioProvider)));

final preferenceEmailProvider = FutureProvider.autoDispose<bool>((ref) async {
  return (await ref.read(depotProfilProvider).preferenceEmail()).deballer();
});

final doubleAuthentificationProvider = FutureProvider.autoDispose<StatutDoubleAuthentification>((ref) async {
  return (await ref.read(depotProfilProvider).statutDoubleAuthentification()).deballer();
});

final rolesEquipeProvider = FutureProvider.autoDispose<List<RoleEquipe>>((ref) async {
  return (await ref.read(depotProfilProvider).rolesEquipe()).deballer();
});

final membresEquipeProvider = FutureProvider.autoDispose<List<MembreEquipe>>((ref) async {
  return (await ref.read(depotProfilProvider).membresEquipe()).deballer();
});
