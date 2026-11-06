import 'package:cnx_mobile/modules/profil/modeles_profil.dart';
import 'package:cnx_mobile/noyau/session/utilisateur.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Profil', () {
    final utilisateur = Utilisateur.depuisJson({
      'id': 3,
      'first_name': 'Awa',
      'last_name': 'DIALLO',
      'email': 'awa@exemple.org',
      'status': 'client-manager',
      'moderator': 'client-manager',
      'organization_name': 'Ancien texte',
      'enterprise': {'id': 9, 'name': 'NOVALIS'},
      'created_at': '2026-10-02T09:00:00',
      'password_updated_at': '2026-10-30T09:00:00',
      'profile_completion_percentage': 33,
      'profile_completion_missing_fields': ['phone', 'description'],
      'is_active': true,
    });

    test('lecture : entreprise réelle prioritaire, dates, complétion', () {
      expect(utilisateur.organisation, 'NOVALIS');
      expect(utilisateur.creeLe?.month, 10);
      expect(utilisateur.motDePasseModifieLe?.day, 30);
      expect(utilisateur.champsManquants, ['phone', 'description']);
      expect(utilisateur.estActif, isTrue);
    });

    test('formulaire : fonction recopiée du statut gardée, modification détectée', () {
      final valeurs = ValeursProfil.de(utilisateur);
      expect(valeurs.fonction, 'client-manager');
      final modifiees = ValeursProfil(
        prenom: valeurs.prenom,
        nom: valeurs.nom,
        organisation: valeurs.organisation,
        expertise: 'Industrie',
        pays: valeurs.pays,
        fonction: valeurs.fonction,
        telephone: valeurs.telephone,
        description: valeurs.description,
      );
      expect(valeurs.differeDe(valeurs), isFalse);
      expect(modifiees.differeDe(valeurs), isTrue);
    });

    test('sécurité et équipe : lecture des réponses', () {
      expect(StatutDoubleAuthentification.depuisJson({'enabled': false, 'pending_confirmation': true}).enAttenteConfirmation, isTrue);
      expect(ConfigurationDoubleAuthentification.depuisJson({'secret_key': 'ABCD1234'}).cleSecrete, 'ABCD1234');
      expect(lireCodesRecuperation({'recovery_codes': ['a-1', 'b-2']}), ['a-1', 'b-2']);
      final membre = MembreEquipe.depuisJson({'id': 4, 'full_name': 'Marc OBAME', 'email': 'm@x.org', 'role': 'client-collaborateur', 'role_id': null});
      expect(membre.idRole, isNull);
      expect(membre.role, 'client-collaborateur');
    });
  });
}
