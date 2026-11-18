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
  'client.support.submitted.enterprise': 'client.requests.view-enterprise',
  'client.support.create': 'client.requests.create',
  'client.support.create.attach': 'client.requests.create',
  'client.support.messages.send': 'client.requests.comment',
  'client.support.messages.attach': 'client.requests.comment',
  'client.pipeline': 'client.projects.view',
  'client.appointments': 'client.appointments.view',
  'client.appointments.request': 'client.appointments.request',
  'client.appointments.request.invite': 'client.appointments.request',
  'client.pipeline.appointments.book': 'client.appointments.request',
  'client.documents': 'client.documents.view',
  'client.pipeline.opportunities': 'client.projects.write',
  'client.pipeline.offers': 'client.projects.write',
  'client.pipeline.general.support-request': 'client.requests.create',
  'client.pipeline.offer-validation': 'client.projects.write',
  'client.pipeline.documents.upload': 'client.projects.write',
  'client.pipeline.exchanges.send': 'client.projects.write',
  // Mes demandes (accueil client du site web).
  'client.home.request': 'client.requests.create',
  'client.home.domains': 'capability-domains.view',
  'client.home.domains.detail': 'capability-domains.view',
  'client.home.domains.engage': 'capability-domains.engage',
  'client.home.domains.request-offer': 'client.requests.create',
  'client.home.domains.validate-offer': 'client.projects.write',
  'client.home.platforms': 'platforms.view',
  'client.home.platforms.detail': 'platforms.view',
  'client.home.platforms.request-access': 'client.requests.create',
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

  bool get _aDesDroitsDetailles =>
      roleEntrepriseFourni || permissions.any((p) => p.startsWith('client.') && !_estAncienne(p));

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

// Parents qui ne se déduisent pas du nom (même arbre que GET /rbac-permissions).
const _parentsForces = {'client.support.messages': 'client.support.detail'};

// « client.pipeline.phases.details » donne client.pipeline, client.pipeline.phases, client.pipeline.phases.details.
List<String> _lignage(String privilege) {
  final force = _parentsForces[privilege];
  if (force != null) return [..._lignage(force), privilege];
  final morceaux = privilege.split('.');
  if (morceaux.length <= 2) return [privilege];
  return [..._lignage(morceaux.take(morceaux.length - 1).join('.')), privilege];
}
