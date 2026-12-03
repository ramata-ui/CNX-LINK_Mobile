import 'package:flutter/material.dart';

import '../pipeline/modeles_pipeline.dart';
import '../pipeline/regles_pipeline.dart';
import '../support/modeles_support.dart';
import '../support/regles_support.dart' show estTypeProjet, typeDeLaCible, typeDeLibelle;
import 'modeles_mes_demandes.dart';

// Règles de Mes demandes, reprises de l'accueil client du site web
// (fonctionnalites/accueil/utilitaires et hooks).

// « Technique » et « Moyenne » : les valeurs les plus proches d'une demande
// d'accès ou d'offre parmi celles qu'accepte le serveur, modifiables avant envoi.
const _typeDemande = 'Technique';
const _prioriteDemande = 'Moyenne';

PreRemplissageRequete demandeAcces(PlateformeCnx plateforme) => PreRemplissageRequete(
  cible: CibleRequete(idPlateforme: plateforme.id, nom: plateforme.nom),
  sujet: "Demande d'accès à ${plateforme.nom}",
  type: _typeDemande,
  priorite: _prioriteDemande,
  description:
      "Bonjour,\n\nJe souhaite obtenir l'accès à ${plateforme.nom} pour mon compte.\n\nMerci de votre retour.",
);

PreRemplissageRequete demandeOffre(
  DomaineCapacite domaine,
  OffreCapacite offre,
) => PreRemplissageRequete(
  sujet: 'Demande — ${domaine.nom} / ${offre.libelle}',
  type: _typeDemande,
  priorite: _prioriteDemande,
  description:
      "Bonjour,\n\nJe souhaite adresser une demande concernant l'offre « ${offre.libelle} » du domaine ${domaine.nom}.\n\nMerci de votre retour.",
  idOffre: offre.id,
  // Domaine posé aussi sur la requête : l'opportunité générée en hérite.
  idDomaine: domaine.id,
  cible: CibleRequete(idDomaine: domaine.id, nom: domaine.nom, code: domaine.code),
);

PreRemplissageRequete demandeEngagement(DomaineCapacite domaine) => PreRemplissageRequete(
  sujet: 'Engagement — ${domaine.nom}',
  type: _typeDemande,
  priorite: _prioriteDemande,
  description:
      "Bonjour,\n\nJe souhaite m'engager sur le domaine ${domaine.nom} (${domaine.sousTitre}) et échanger sur les offres disponibles.\n\nMerci de votre retour.",
  idDomaine: domaine.id,
  cible: CibleRequete(idDomaine: domaine.id, nom: domaine.nom, code: domaine.code),
);

// « Adresser une demande de support » depuis le détail d'un domaine.
PreRemplissageRequete demandeSupport(DomaineCapacite domaine) => PreRemplissageRequete(
  idDomaine: domaine.id,
  cible: CibleRequete(idDomaine: domaine.id, nom: domaine.nom, code: domaine.code),
);

// Petits mots ignorés dans un sigle : « Socle technique et infrastructure » donne STI.
const _motsIgnores = {
  'et',
  'de',
  'la',
  'le',
  'les',
  'un',
  'une',
  'des',
  'du',
  'à',
  'au',
  'aux',
  'en',
  'sur',
  'pour',
  'par', //
  'the', 'of', 'and', 'a', 'an', 'to', 'for', 'in', 'on',
};

// Accroche suivie de l'abréviation entre parenthèses : celle saisie, sinon les initiales.
String ajouterAbreviation(String accroche, String abreviation) {
  if (abreviation.trim().isNotEmpty) return '$accroche (${abreviation.trim()})';
  final mots = accroche
      .trim()
      .split(RegExp(r'\s+'))
      .where((m) => m.length > 2 && !_motsIgnores.contains(m.toLowerCase()))
      .toList();
  if (mots.length < 2) return accroche;
  return '$accroche (${mots.map((m) => m[0].toUpperCase()).join()})';
}

// Couleur du domaine saisie par l'administration (#rrggbb), sinon le vert CNX.
Color couleurDomaine(String couleur) {
  final hexa = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(couleur.trim());
  return hexa == null ? const Color(0xFF099955) : Color(int.parse('FF${hexa.group(1)}', radix: 16));
}

// Icônes de la palette du site web (noms Lucide), en équivalents Material.
const _icones = <String, IconData>{
  'Factory': Icons.factory_outlined,
  'Database': Icons.storage_rounded,
  'Smartphone': Icons.smartphone_rounded,
  'Users': Icons.groups_outlined,
  'Wallet': Icons.account_balance_wallet_outlined,
  'GraduationCap': Icons.school_outlined,
  'Rocket': Icons.rocket_launch_outlined,
  'ShieldCheck': Icons.verified_user_outlined,
  'Cpu': Icons.memory_rounded,
  'Globe': Icons.public_rounded,
  'BarChart3': Icons.bar_chart_rounded,
  'Layers': Icons.layers_outlined,
  'Settings': Icons.settings_outlined,
  'Handshake': Icons.handshake_outlined,
  'Truck': Icons.local_shipping_outlined,
  'Building2': Icons.business_rounded,
  'LineChart': Icons.show_chart_rounded,
  'Boxes': Icons.inventory_2_outlined,
  'Network': Icons.hub_outlined,
  'Sparkles': Icons.auto_awesome_outlined,
  'IdCard': Icons.badge_outlined,
  'GitBranch': Icons.account_tree_outlined,
  'ArrowLeftRight': Icons.swap_horiz_rounded,
  'Zap': Icons.bolt_rounded,
  'Server': Icons.dns_outlined,
  'RefreshCw': Icons.sync_rounded,
  'LifeBuoy': Icons.support_rounded,
  'DatabaseBackup': Icons.backup_outlined,
};

IconData iconeDomaine(String nom) => _icones[nom] ?? Icons.auto_awesome_outlined;

// Codes des types d'une affaire (project_types), pour la rattacher à un domaine.
Set<String> _codesTypes(AffairePipeline affaire) {
  final types = affaire.champsBruts['project_types'];
  return {
    if (types is List)
      for (final t in types)
        if (t is Map && t['code'] is String) t['code'] as String,
  };
}

// Opportunités, offres et projets du compte sur ce domaine.
Map<EtapePipeline, int> repartitionDomaine(
  DomaineCapacite domaine,
  List<AffairePipeline> affaires,
) {
  final duDomaine = domaine.code.isEmpty
      ? const <AffairePipeline>[]
      : affaires.where((a) => _codesTypes(a).contains(domaine.code));
  return {
    for (final etape in EtapePipeline.values)
      etape: duDomaine.where((a) => etapeDe(a) == etape).length,
  };
}

// Suivi d'une offre demandée : les demandes du compte qui la portent, et les
// éléments du pipeline qui en sont nés.
({List<RequeteSupport> demandes, List<AffairePipeline> elements}) suiviOffre(
  OffreCapacite offre,
  List<RequeteSupport> requetes,
  List<AffairePipeline> affaires,
) {
  final demandes = requetes.where((r) => r.idOffre == offre.id).toList();
  final elements = [
    for (final d in demandes)
      if (d.idProjet != null) ...affaires.where((a) => a.id == d.idProjet),
  ];
  return (demandes: demandes, elements: elements);
}

// Offres du domaine déjà demandées par le compte : requête active connue du
// serveur, ou requête du compte qui porte l'offre.
List<OffreCapacite> offresEnCours(
  DomaineCapacite domaine,
  Set<int> idsOffresEnCours,
  List<RequeteSupport> requetes,
) => domaine.offres
    .where((o) => idsOffresEnCours.contains(o.id) || requetes.any((r) => r.idOffre == o.id))
    .toList();

// Nombre d'offres en cours sur tous les domaines (ligne de l'accueil).
int nombreOffresEnCours(CatalogueCapacites catalogue, List<RequeteSupport> requetes) => catalogue
    .domaines
    .fold(0, (total, d) => total + offresEnCours(d, catalogue.idsOffresEnCours, requetes).length);

// « 1 domaine », « 3 domaines ».
String pluriel(int nombre, String mot, [String? motPluriel]) =>
    '$nombre ${nombre > 1 ? (motPluriel ?? '${mot}s') : mot}';

// Sous-titre d'une carte domaine : projets et offres si engagé, offres disponibles sinon.
String resumeDomaine(DomaineCapacite domaine) {
  final disponibles = domaine.offres.where((o) => o.disponible).length;
  if (domaine.estEngage) {
    return '${pluriel(domaine.nombreProjets, 'projet')} · ${pluriel(domaine.offres.length, 'offre')}';
  }
  if (disponibles == 0) return 'Aucune offre disponible';
  return pluriel(disponibles, 'offre disponible', 'offres disponibles');
}

// Type de la demande rapide : celui de la cible, sinon celui du libellé
// pré-rempli. Sans type, ou pour un type « Projet » (projet à choisir), la
// demande passe par le formulaire complet.
TypeSupport? typeDemandeRapide(List<CategorieSupport> categories, PreRemplissageRequete demande) {
  final choix = typeDeLaCible(categories, demande.cible) ?? typeDeLibelle(categories, demande.type);
  if (choix == null || estTypeProjet(choix.type)) return null;
  return choix.type;
}

// Priorité pré-remplie retrouvée par son code ou son libellé.
String? prioriteParDefaut(List<PrioriteRequete> priorites, String? voulue) {
  final cle = (voulue ?? '').toLowerCase();
  return priorites
          .where((p) => p.code.toLowerCase() == cle || p.libelle.toLowerCase() == cle)
          .firstOrNull
          ?.code ??
      priorites.firstOrNull?.code;
}

// Accès du compte à une plateforme, et l'action proposée.
enum StatutPlateforme {
  actif('Accès actif'),
  nonActive('Non activé'),
  surDemande('Sur demande');

  const StatutPlateforme(this.libelle);

  final String libelle;
}

// CNX ONE a son propre état (vérifié auprès du serveur) ; les autres lisent l'accès réel du compte.
StatutPlateforme statutPlateforme(
  PlateformeCnx plateforme, {
  required Map<int, bool> acces,
  required bool cnxOneActif,
}) {
  if (plateforme.aUnAccesNatif) {
    return cnxOneActif ? StatutPlateforme.actif : StatutPlateforme.nonActive;
  }
  return acces[plateforme.id] == true ? StatutPlateforme.actif : StatutPlateforme.surDemande;
}
