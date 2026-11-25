import 'package:flutter/material.dart';

import '../../noyau/navigation/routes.dart';

// Règles du chat Linky reprises du site web (fonctionnalites/assistant/utilitaires) :
// questions de départ selon l'écran et les droits, écran envoyé au serveur, et
// liens des réponses ramenés aux écrans de l'application.

class QuestionLinky {
  const QuestionLinky(this.texte, this.icone, [this.privilege]);

  final String texte;
  final IconData icone;

  // La question n'est proposée qu'avec ce privilège : jamais une action que le compte ne peut pas faire.
  final String? privilege;
}

const messageAccueilLinky =
    'Bonjour, je suis Linky 👋 Posez-moi une question sur la navigation dans CNX LINK.';

// Nombre de questions proposées au départ d'une conversation.
const _nombreQuestions = 5;

const _accueil = [
  QuestionLinky(
    'Comment créer une nouvelle requête ?',
    Icons.note_add_outlined,
    'client.home.request',
  ),
  QuestionLinky(
    "Comment m'engager sur un domaine de capacités ?",
    Icons.layers_outlined,
    'client.home.domains',
  ),
  QuestionLinky(
    "Comment demander l'accès à une plateforme ?",
    Icons.key_outlined,
    'client.home.platforms',
  ),
  QuestionLinky('Que montre mon tableau de bord ?', Icons.dashboard_outlined, 'client.dashboard'),
];

const _requetes = [
  QuestionLinky(
    'Comment créer une nouvelle requête ?',
    Icons.note_add_outlined,
    'client.support.create',
  ),
  QuestionLinky(
    "Comment suivre l'avancement de ma requête ?",
    Icons.checklist_rounded,
    'client.support.submitted',
  ),
  QuestionLinky(
    'Que veut dire chaque statut de requête ?',
    Icons.assignment_outlined,
    'client.support',
  ),
  QuestionLinky(
    'Comment joindre un fichier à un message ?',
    Icons.attach_file_rounded,
    'client.support.messages',
  ),
  QuestionLinky(
    'Où voir les requêtes reçues par mon entreprise ?',
    Icons.inbox_outlined,
    'client.support.received',
  ),
];

const _rendezVous = [
  QuestionLinky(
    'Comment demander un rendez-vous ?',
    Icons.event_available_outlined,
    'client.appointments.request',
  ),
  QuestionLinky(
    'Comment rejoindre une visio ?',
    Icons.videocam_outlined,
    'client.appointments.detail',
  ),
  QuestionLinky(
    'Où voir les rendez-vous de mon entreprise ?',
    Icons.calendar_month_outlined,
    'client.appointments.enterprise',
  ),
  QuestionLinky(
    'Où retrouver les enregistrements ?',
    Icons.find_in_page_outlined,
    'client.appointments.recordings',
  ),
  QuestionLinky(
    'Comment synchroniser avec mon agenda ?',
    Icons.sync_rounded,
    'client.appointments.calendar-sync',
  ),
];

const _pipeline = [
  QuestionLinky(
    'Quelle différence entre opportunité, offre et projet ?',
    Icons.view_kanban_outlined,
    'client.pipeline',
  ),
  QuestionLinky(
    'Comment valider une offre ?',
    Icons.verified_outlined,
    'client.pipeline.offer-validation',
  ),
  QuestionLinky(
    'Comment suivre les phases et les tâches ?',
    Icons.checklist_rounded,
    'client.pipeline.phases',
  ),
  QuestionLinky(
    "Où trouver les documents d'un projet ?",
    Icons.folder_open_outlined,
    'client.pipeline.documents',
  ),
  QuestionLinky(
    "Comment échanger avec l'équipe du projet ?",
    Icons.chat_outlined,
    'client.pipeline.exchanges',
  ),
];

const _documents = [
  QuestionLinky('Comment retrouver un document ?', Icons.find_in_page_outlined, 'client.documents'),
  QuestionLinky(
    "Quelle différence entre mes documents et ceux de l'entreprise ?",
    Icons.account_tree_outlined,
    'client.documents.mine',
  ),
  QuestionLinky(
    'Où voir les documents partagés avec moi ?',
    Icons.share_outlined,
    'client.documents.shared',
  ),
  QuestionLinky(
    'Comment télécharger un document ?',
    Icons.download_rounded,
    'client.documents.download',
  ),
];

const _annonces = [
  QuestionLinky(
    'Comment réagir à une annonce ?',
    Icons.auto_awesome_outlined,
    'client.announcements.detail',
  ),
  QuestionLinky(
    'Comment commenter et mentionner un collègue ?',
    Icons.forum_outlined,
    'client.announcements.comments',
  ),
  QuestionLinky(
    "Comment télécharger les pièces jointes d'une annonce ?",
    Icons.download_rounded,
    'client.announcements.detail',
  ),
];

const _cnxBrand = [
  QuestionLinky("C'est quoi CNX Brand ?", Icons.palette_outlined, 'client.brand'),
  QuestionLinky(
    'Comment télécharger les éléments de la marque ?',
    Icons.download_rounded,
    'client.brand.download',
  ),
];

const _profil = [
  QuestionLinky('Comment modifier mon profil ?', Icons.manage_accounts_outlined),
  QuestionLinky('Comment activer la double authentification ?', Icons.verified_user_outlined),
  QuestionLinky('Comment changer mon adresse e-mail ?', Icons.edit_note_rounded),
  QuestionLinky('Comment changer mon mot de passe ?', Icons.key_outlined),
];

const _parametres = [
  QuestionLinky('Comment activer les notifications ?', Icons.notifications_none_rounded),
  QuestionLinky('Comment changer mon mot de passe ?', Icons.key_outlined),
  QuestionLinky('Comment activer la double authentification ?', Icons.verified_user_outlined),
];

// Toujours possibles une fois connecté, en complément.
const _communes = [
  QuestionLinky('Comment contacter le support ?', Icons.support_rounded),
  QuestionLinky('Où trouver la documentation ?', Icons.description_outlined),
];

List<QuestionLinky> _questionsDeLEcran(String chemin) {
  bool sous(String racine) =>
      chemin == racine || chemin.startsWith('$racine/') || chemin.startsWith('$racine?');
  if (sous(Routes.requetes)) return _requetes;
  if (sous(Routes.rendezVous)) return _rendezVous;
  if (sous(Routes.pipeline)) return _pipeline;
  if (sous(Routes.documents)) return _documents;
  if (sous(Routes.annonces)) return _annonces;
  if (sous(Routes.cnxBrand)) return _cnxBrand;
  if (sous(Routes.securite)) return _parametres;
  if (sous(Routes.profil)) return _profil;
  return _accueil;
}

// Questions de départ pour l'écran ouvert, sans doublon, seulement celles dont
// le compte a le privilège, complétées par les questions communes.
List<QuestionLinky> questionsLinky(String chemin, bool Function(String privilege) peut) {
  final vues = <String>{};
  return [..._questionsDeLEcran(chemin), ..._communes]
      .where((q) => vues.add(q.texte) && (q.privilege == null || peut(q.privilege!)))
      .take(_nombreQuestions)
      .toList();
}

// Écran de l'application traduit en adresse du site web (espace client /user) :
// Linky connaît les écrans du site et peut ainsi répondre « vous y êtes déjà ».
String ecranWebDe(String chemin) {
  final uri = Uri.parse(chemin);
  final segments = uri.pathSegments;
  final id = segments.length > 1 ? segments[1] : null;
  return switch (segments.firstOrNull) {
    'pipeline' => id == null ? '/user/projets' : '/user/projets/$id',
    'rendez-vous' => '/user/rdv',
    'documents' => '/user/mediatech',
    'requetes' =>
      uri.queryParameters['onglet'] == null
          ? '/user/requests'
          : '/user/requests?tab=${uri.queryParameters['onglet']}',
    'annonces' => id == null ? '/user/announcements' : '/user/announcements/$id',
    'mes-demandes' => '/user',
    'cnx-brand' => '/user/cnx-brand',
    'documentation' => '/user/documentation',
    'profil' => segments.contains('securite') ? '/user/settings/notifications' : '/user/profile',
    _ => '/user/dashboard',
  };
}

// Noms lisibles des écrans, par segment d'adresse, comme le menu du site web.
const _nomsEcrans = {
  'dashboard': 'Tableau de bord',
  'user': 'Mes demandes',
  'requetes': 'Requêtes',
  'requests': 'Requêtes',
  'rdv': 'Rendez-vous',
  'projets': "Pipeline d'affaires",
  'mediatech': 'Documents',
  'spots': 'Annonces',
  'announcements': 'Annonces',
  'cnx-brand': 'CNX Brand',
  'profile': 'Profil',
  'settings': 'Paramètres',
  'documentation': 'Documentation',
};

// Texte d'un lien donné sans texte (adresse brute) : le nom de l'écran, ou le site.
String nomLien(String adresse) {
  final uri = Uri.tryParse(adresse);
  if (uri == null) return 'Ouvrir le lien';
  if (uri.scheme == 'mailto' || uri.scheme == 'tel') return uri.path;
  if (routeAppDe(adresse) == null) {
    return uri.host.isEmpty ? 'Ouvrir le lien' : uri.host.replaceFirst(RegExp('^www\\.'), '');
  }
  final connu = uri.pathSegments.reversed.where(_nomsEcrans.containsKey).firstOrNull;
  return connu == null ? 'Ouvrir la page' : _nomsEcrans[connu]!;
}

// Lien d'une réponse de Linky vers un écran de CNX LINK (site web, quel que soit
// le domaine), ramené à l'écran de l'application ; null pour un site externe,
// à ouvrir dans le navigateur.
String? routeAppDe(String adresse) {
  final uri = Uri.tryParse(adresse);
  if (uri == null) return null;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.isEmpty || (segments.first != 'user' && segments.first != 'dashboard')) return null;
  final section = segments.length > 1 ? segments[1] : '';
  final id = segments.length > 2 ? segments[2] : null;
  return switch (section) {
    '' => segments.first == 'user' ? Routes.mesDemandes : Routes.tableauDeBord,
    'dashboard' => Routes.tableauDeBord,
    'requests' || 'requetes' => Routes.requetes,
    'rdv' => id == null ? Routes.rendezVous : Routes.versDetailRendezVous(id),
    'projets' => id == null ? Routes.pipeline : Routes.versFicheProjet(id),
    'mediatech' => Routes.documents,
    'announcements' || 'spots' => id == null ? Routes.annonces : Routes.versDetailAnnonce(id),
    'cnx-brand' => Routes.cnxBrand,
    'documentation' => Routes.documentation,
    'profile' => Routes.profil,
    'settings' => Routes.securite,
    _ => Routes.tableauDeBord,
  };
}
