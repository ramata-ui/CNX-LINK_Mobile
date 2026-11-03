import 'utilisateur.dart';

// Droits d'accès aux modules, même règle que le site web (utilitaires/permissions/privileges.ts).
//
// - Compte d'une entreprise cliente avec droits détaillés : le privilège et tous
//   ses parents doivent être présents (client.pipeline.phases.details demande
//   aussi client.pipeline.phases et client.pipeline).
// - Sinon, ancien modèle : tout est ouvert hors entreprise ; dans une entreprise,
//   l'ancienne permission équivalente est exigée.

// Rôles qui désignent un membre d'une entreprise cliente.
const _rolesEntreprise = {'client-manager-admin', 'client-manager', 'client-collaborateur'};

// Ancienne permission de chaque privilège ; absent = ouvert à tous.
const _anciennesPermissions = {
  'client.support': 'client.requests.view',
  'client.pipeline': 'client.projects.view',
  'client.documents': 'client.documents.view',
  'client.pipeline.opportunities': 'client.projects.write',
  'client.pipeline.offers': 'client.projects.write',
  'client.pipeline.general.support-request': 'client.requests.create',
  'client.pipeline.offer-validation': 'client.projects.write',
  'client.pipeline.documents.upload': 'client.projects.write',
  'client.pipeline.exchanges.send': 'client.projects.write',
};

// Privilèges réservés, dans l'ancien modèle, à une permission globale (ou au super-admin).
const _permissionsGlobales = {
  'client.pipeline.general.budget': 'projects.view-budget',
  // Fermés par défaut pour tout compte client : seule la permission du même nom les ouvre.
  'client.pipeline.exchanges.delete': 'client.pipeline.exchanges.delete',
  'client.pipeline.exchanges.edit': 'client.pipeline.exchanges.edit',
};

extension PrivilegesUtilisateur on Utilisateur {
  bool get estMembreEntreprise =>
      (roleEntreprise != null && idEntreprise != null) || roles.any(_rolesEntreprise.contains);

  bool get _aDesDroitsDetailles => roleEntrepriseFourni || permissions.any((p) => p.startsWith('client.') && !_estAncienne(p));

  bool peut(String privilege) {
    if (estMembreEntreprise && _aDesDroitsDetailles) {
      return _lignage(privilege).every(permissions.contains);
    }
    final globale = _permissionsGlobales[privilege];
    if (globale != null) return roles.contains('super-admin') || permissions.contains(globale);
    final ancienne = _anciennesPermissions[privilege];
    return ancienne == null || !estMembreEntreprise || permissions.contains(ancienne);
  }
}

bool _estAncienne(String permission) => _anciennesPermissions.containsValue(permission);

// « client.pipeline.phases.details » donne client.pipeline, client.pipeline.phases, client.pipeline.phases.details.
List<String> _lignage(String privilege) {
  final morceaux = privilege.split('.');
  return [for (var i = 2; i <= morceaux.length; i++) morceaux.take(i).join('.')];
}
