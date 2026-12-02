import 'package:flutter/material.dart';

import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur.dart';
import '../pipeline/regles_pipeline.dart';
import 'modeles_documents.dart';

// Règles du module Documents côté client, reprises du site web
// (mediatheque/hooks/use-droits-documents-entreprises.ts et utilitaires).

// Modules de la zone « Autres », dans l'ordre par défaut du site web.
enum AutreModule {
  support('support', 'Requêtes', Color(0xFFB4531F), Icons.support_agent_rounded),
  rendezVous('appointments', 'Rendez-vous', Color(0xFF7C3AED), Icons.event_rounded),
  annonces('announcements', 'Annonces', Color(0xFFB53434), Icons.campaign_outlined);

  const AutreModule(this.code, this.libelle, this.couleur, this.icone);

  final String code;
  final String libelle;
  final Color couleur;
  final IconData icone;

  String get cle => 'module:$code';
}

// Couleur et icône de chaque étape, comme les cartes du site web.
const couleursEtape = {
  EtapePipeline.opportunite: Color(0xFF3B4BB8),
  EtapePipeline.offre: Color(0xFFB4531F),
  EtapePipeline.projet: Color(0xFF099955),
};

const iconesEtape = {
  EtapePipeline.opportunite: Icons.track_changes_rounded,
  EtapePipeline.offre: Icons.description_outlined,
  EtapePipeline.projet: Icons.work_outline_rounded,
};

// Libellés des zones du pipeline : « Opportunités », « Offres », « Projets ».
const libellesZone = {
  EtapePipeline.opportunite: 'Opportunités',
  EtapePipeline.offre: 'Offres',
  EtapePipeline.projet: 'Projets',
};

String libelleNombreElements(EtapePipeline etape, int nombre) {
  final mot = switch (etape) {
    EtapePipeline.opportunite => 'opportunité',
    EtapePipeline.offre => 'offre',
    EtapePipeline.projet => 'projet',
  };
  return '$nombre $mot${nombre > 1 ? 's' : ''}';
}

String libelleNombreFichiers(int nombre) => '$nombre fichier${nombre > 1 ? 's' : ''}';

// Famille d'un document de projet : stratégique (contrats, devis…), tactique (charte, livrables…) ou opérationnel.
enum FamilleDocuments { strategique, tactique, operationnel }

// Ancienne règle par statut, pour un compte qui n'a pas de rôle d'entreprise.
const _statutsParFamille = {
  FamilleDocuments.strategique: [
    'super-admin',
    'admin',
    'sponsor',
    'client',
    'client-promoter',
    'prospect',
    'assistant',
  ],
  FamilleDocuments.tactique: [
    'super-admin',
    'admin',
    'sponsor',
    'copil',
    'client',
    'client-promoter',
    'prospect',
    'assistant',
    'partenaire',
  ],
  FamilleDocuments.operationnel: [
    'super-admin',
    'admin',
    'sponsor',
    'copil',
    'cso',
    'cs',
    'client',
    'client-promoter',
    'prospect',
    'assistant',
    'partenaire',
  ],
};

const _motsTactiquesType = ['business_case', 'charte', 'livrable'];
const _motsTactiquesNom = ['business_case', 'chart', 'charte', 'livrable'];
const _motsStrategiquesType = [
  'contrat',
  'tdr',
  'offre',
  'lettre_commande',
  'lettre_administrative',
  'lettre_acceptation',
  'devis',
  'facture',
];
const _motsStrategiquesNom = [
  'contrat',
  'contract',
  'tdr',
  'offre',
  'offer',
  'order_letter',
  'administrative_letter',
  'devis',
  'quote',
  'facture',
  'invoice',
];

String _normaliser(String? valeur) {
  const accents = {
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'î': 'i',
    'ï': 'i',
    'ô': 'o',
    'ö': 'o',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
  };
  final minuscules = (valeur ?? '').trim().toLowerCase();
  return minuscules.split('').map((c) => accents[c] ?? c).join();
}

FamilleDocuments familleDocument(DocumentEspace document) {
  final champsType = [_normaliser(document.codeType).replaceAll(RegExp(r'\s+'), '_')];
  final champsNom = [_normaliser(document.nom)];
  bool contient(List<String> champs, List<String> mots) =>
      champs.any((champ) => mots.any(champ.contains));
  if (contient(champsType, _motsTactiquesType) || contient(champsNom, _motsTactiquesNom)) {
    return FamilleDocuments.tactique;
  }
  if (contient(champsType, _motsStrategiquesType) || contient(champsNom, _motsStrategiquesNom)) {
    return FamilleDocuments.strategique;
  }
  return FamilleDocuments.operationnel;
}

// Droits du compte sur le module Documents (côté client : par privilège).
class DroitsDocuments {
  const DroitsDocuments._(this._utilisateur);

  factory DroitsDocuments.de(Utilisateur utilisateur) => DroitsDocuments._(utilisateur);

  final Utilisateur _utilisateur;

  bool get _estRoleEntreprise =>
      _utilisateur.roleEntreprise != null && _utilisateur.idEntreprise != null;

  bool get voir =>
      _utilisateur.peut('client.documents') && _utilisateur.peut('client.documents.spaces');

  bool get ouvrir => _utilisateur.peut('client.documents.download');

  // Déposer dans une opportunité, une offre ou un projet ouvert (rubrique « Documents »).
  bool get deposer => _utilisateur.peut('client.pipeline.documents.upload');

  bool get voirDocumentsPhases => _utilisateur.peut('client.pipeline.phases.documents');

  // Étapes du pipeline dont l'espace est visible.
  List<EtapePipeline> get etapes => [
    for (final etape in const [
      EtapePipeline.opportunite,
      EtapePipeline.offre,
      EtapePipeline.projet,
    ])
      if (_utilisateur.peut(etape.privilege) &&
          _utilisateur.peut('client.documents.spaces.pipeline'))
        etape,
  ];

  // Jamais l'espace Rendez-vous sans accès aux enregistrements des rendez-vous.
  List<AutreModule> get modules => [
    for (final module in AutreModule.values)
      if (_utilisateur.peut('client.documents.spaces.${module.code}') &&
          (module != AutreModule.rendezVous || _utilisateur.peut('client.appointments.recordings')))
        module,
  ];

  bool voitFamille(FamilleDocuments famille) {
    if (_estRoleEntreprise) return _utilisateur.peut('client.documents');
    return _statutsParFamille[famille]!.contains(_utilisateur.statut ?? '');
  }

  // Les nombres du serveur comptent aussi les documents masqués à l'écran : on les cache alors.
  bool get masqueNombres => FamilleDocuments.values.any((famille) => !voitFamille(famille));

  bool voitDocument(DocumentEspace document) => voitFamille(familleDocument(document));
}

// Documents regroupés par catégorie, dans l'ordre du catalogue ; « Sans catégorie » en dernier.
List<GroupeCategorie> grouperParCategorie(
  List<DocumentEspace> documents,
  List<CategorieDocument> categories,
) {
  final ordre = {for (final (index, categorie) in categories.indexed) categorie.id: index};
  final libelles = {for (final categorie in categories) categorie.id: categorie.libelle};
  final groupes = <String, ({int? id, String libelle, List<DocumentEspace> documents})>{};
  for (final document in documents) {
    final id = document.idCategorie;
    final cle = id == null ? 'none' : '$id';
    final libelle = id == null
        ? 'Sans catégorie'
        : libelles[id] ?? document.libelleCategorie ?? 'Catégorie $id';
    groupes
        .putIfAbsent(cle, () => (id: id, libelle: libelle, documents: <DocumentEspace>[]))
        .documents
        .add(document);
  }
  final liste = [
    for (final MapEntry(:key, :value) in groupes.entries)
      GroupeCategorie(
        cle: key,
        idCategorie: value.id,
        libelle: value.libelle,
        documents: value.documents,
      ),
  ];
  liste.sort((a, b) {
    if (a.idCategorie == null) return 1;
    if (b.idCategorie == null) return -1;
    final rang = (ordre[a.idCategorie] ?? 999).compareTo(ordre[b.idCategorie] ?? 999);
    return rang != 0 ? rang : a.idCategorie!.compareTo(b.idCategorie!);
  });
  return liste;
}

// Couleur d'un dossier de la zone « Autres », d'après sa clé.
Color couleurDossier(String cle) {
  if (cle.contains('support') || cle.startsWith('request:')) return AutreModule.support.couleur;
  if (cle.contains('appointment')) return AutreModule.rendezVous.couleur;
  if (cle.contains('announcement') || cle.startsWith('event:')) return AutreModule.annonces.couleur;
  return const Color(0xFF354155);
}
