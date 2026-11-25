import 'package:flutter/material.dart';

// Contenu du centre d'aide, repris du site web
// (fonctionnalites/documentation/api/contenu-utilisateur.ts). Le site l'écrit
// en dur tant que le serveur ne le sert pas ; l'application fait de même.
// Les captures d'écran et les guides vidéo du site ne sont pas repris : ce
// sont des fichiers du site, filmés surtout sur ordinateur.

// Point d'un article : un geste ou un bloc de l'écran.
class EtapeDocumentation {
  const EtapeDocumentation({
    required this.titre,
    required this.texte,
    this.privilege,
    this.permission,
  });

  final String titre;
  final String texte;

  // Droit qui affiche ce bloc dans l'application : sans lui, le point est masqué.
  final String? privilege;

  // Idem pour un bloc gardé par une permission sans privilège propre (« Mon équipe »).
  final String? permission;
}

// Article d'aide : un geste décrit en quelques points.
class ArticleDocumentation {
  const ArticleDocumentation({
    required this.id,
    required this.titre,
    required this.resume,
    required this.etapes,
  });

  final String id;
  final String titre;
  final String resume;
  final List<EtapeDocumentation> etapes;
}

// Module du centre d'aide : une section de l'application et ses articles.
class ModuleDocumentation {
  const ModuleDocumentation({
    required this.id,
    required this.libelle,
    required this.icone,
    required this.categorie,
    required this.ordre,
    required this.description,
    required this.articles,
  });

  final String id;
  final String libelle;
  final IconData icone;

  // Mêmes intitulés que les sections du menu, plus « Compte ».
  final String categorie;

  // Ordre d'affichage dans sa catégorie.
  final int ordre;
  final String description;
  final List<ArticleDocumentation> articles;

  ModuleDocumentation avecArticles(List<ArticleDocumentation> autres) => ModuleDocumentation(
    id: id,
    libelle: libelle,
    icone: icone,
    categorie: categorie,
    ordre: ordre,
    description: description,
    articles: autres,
  );
}

// Modules de l'espace utilisateur. Chaque point porte le droit qui affiche son
// bloc dans l'application : un lecteur sans ce droit ne le voit pas.
const modulesDocumentation = <ModuleDocumentation>[
  ModuleDocumentation(
    id: 'accueil',
    libelle: 'Mes demandes',
    icone: Icons.home_outlined,
    categorie: 'Pilotage',
    ordre: 1,
    description:
        'Les domaines de capacités et les plateformes digitales de CNX 4.0 : suivre où en est votre entreprise, et adresser une demande.',
    articles: [
      ArticleDocumentation(
        id: 'accueil-vue-ensemble',
        titre: 'Lire les domaines de capacités',
        resume: 'Les cartes, leurs badges et leurs compteurs.',
        etapes: [
          EtapeDocumentation(
            titre: 'Domaines et plateformes',
            privilege: 'client.home',
            texte:
                'La page a deux vues, selon votre rôle : Domaines de capacités et Plateformes digitales.',
          ),
          EtapeDocumentation(
            titre: 'Les badges',
            privilege: 'client.home.domains',
            texte:
                "Chaque domaine affiche où en est votre entreprise : Non engagé, À l'étude ou Engagé. « Non engagé » ne ferme pas le domaine : aucune affaire n'y est simplement ouverte.",
          ),
          EtapeDocumentation(
            titre: 'Les compteurs',
            privilege: 'client.home.domains',
            texte:
                "Sous chaque domaine, le nombre d'opportunités, d'offres et de projets de votre entreprise.",
          ),
        ],
      ),
      ArticleDocumentation(
        id: 'accueil-domaine-detail',
        titre: 'Agir sur un domaine',
        resume: 'Ouvrir le détail, faire une requête ou s’engager.',
        etapes: [
          EtapeDocumentation(
            titre: "S'engager",
            privilege: 'client.home.domains.engage',
            texte: "Le bouton « S'engager » lance votre demande d'engagement sur le domaine.",
          ),
          EtapeDocumentation(
            titre: 'Le détail du domaine',
            privilege: 'client.home.domains.detail',
            texte:
                'Cliquez sur une carte : le panneau présente le domaine, vos projets et requêtes, votre référent et les plateformes associées.',
          ),
          EtapeDocumentation(
            titre: 'Les offres du domaine',
            privilege: 'client.home.domains.request-offer',
            texte:
                'Chaque offre disponible a son bouton « Faire une requête », pour une demande déjà rattachée à cette offre.',
          ),
          EtapeDocumentation(
            titre: 'Adresser une requête',
            privilege: 'client.home.domains.engage',
            texte:
                'En bas du panneau, « Adresser une requête » ouvre une demande sur le domaine et « Voir les opportunités, offres et projets » mène à vos affaires.',
          ),
          EtapeDocumentation(
            titre: 'Une question précise ?',
            privilege: 'client.home.request',
            texte:
                'Le bouton « Nouvelle requête », en haut de la page, adresse directement une requête à CNX 4.0, sans quitter la page.',
          ),
        ],
      ),
      ArticleDocumentation(
        id: 'accueil-plateformes',
        titre: 'Les plateformes digitales',
        resume: "CNX LINK, CNX ONE, CNX INFRA : l'état de vos accès.",
        etapes: [
          EtapeDocumentation(
            titre: 'Les cartes',
            privilege: 'client.home.platforms',
            texte:
                'Chaque plateforme affiche son état : Accès actif, Non activé ou Sur demande. Le résumé en tête de page compte vos accès actifs et ceux à activer. Cliquez sur une carte pour voir le détail de la plateforme.',
          ),
          EtapeDocumentation(
            titre: "Demander l'accès",
            privilege: 'client.home.platforms.request-access',
            texte:
                "Sur une plateforme non activée, « Demander l'accès » envoie votre demande à CNX 4.0.",
          ),
        ],
      ),
    ],
  ),
  ModuleDocumentation(
    id: 'dashboard',
    libelle: 'Tableau de bord',
    icone: Icons.dashboard_outlined,
    categorie: 'Pilotage',
    ordre: 0,
    description:
        "Une vue chiffrée de votre activité. Vous n'y voyez que les blocs des modules ouverts à votre rôle.",
    articles: [
      ArticleDocumentation(
        id: 'dashboard-indicateurs',
        titre: 'Les indicateurs clés',
        resume:
            'Une carte par module ouvert à votre rôle : requêtes, documents, annonces, projets.',
        etapes: [
          EtapeDocumentation(
            titre: 'Requêtes reçues en attente',
            privilege: 'client.support',
            texte:
                "Les requêtes qui vous sont adressées par d'autres personnes et qui attendent encore un traitement. Celles que vous avez créées vous-même n'y sont pas comptées. C'est le même chiffre que le badge Requêtes du menu ; un clic ouvre la page Requêtes sur l'onglet « En attente ».",
          ),
          EtapeDocumentation(
            titre: 'Documents',
            privilege: 'client.documents',
            texte:
                "Total de vos documents visibles, en cumulant les pièces jointes (projets, requêtes, annonces) et les fichiers déposés dans le module Documents — c'est le même chiffre que celui affiché en tête de la page Documents. Un clic ouvre la page Documents.",
          ),
          EtapeDocumentation(
            titre: 'Annonces publiées',
            privilege: 'client.announcements',
            texte:
                "Nombre d'annonces publiées depuis le 1er du mois en cours. Un clic ouvre la page Annonces filtrée sur le mois.",
          ),
          EtapeDocumentation(
            titre: 'Projets en cours',
            privilege: 'client.pipeline',
            texte:
                "Nombre de vos projets en Initialisation ou en Réalisation. Les projets clôturés ou en REX n'y sont pas comptés. Un clic ouvre le Pipeline d'affaires sur la pastille « En cours ».",
          ),
        ],
      ),
      ArticleDocumentation(
        id: 'dashboard-graphes',
        titre: 'Les graphiques',
        resume: "L'activité du réseau et la répartition de vos requêtes et de vos documents.",
        etapes: [
          EtapeDocumentation(
            titre: 'Activité du réseau',
            texte:
                "Courbe du nombre d'éléments créés (requêtes, documents, annonces…) sur la période choisie — un bouton bascule entre vue Semaine et vue Mois juste au-dessus du graphique.",
          ),
          EtapeDocumentation(
            titre: 'Requêtes par statut',
            privilege: 'client.support',
            texte:
                "Répartit par statut (En attente, Approuvé, Rejeté, Annulé) les requêtes que vous avez créées vous-même. Ce n'est donc pas le même périmètre que la carte « Requêtes reçues en attente », qui compte les demandes reçues. Les 4 statuts restent dans la légende, même à 0 %.",
          ),
          EtapeDocumentation(
            titre: 'Documents par catégorie',
            privilege: 'client.documents',
            texte:
                'Donut répartissant vos documents par type de fichier (PDF, Documents Word, Tableurs, Présentations, Images, Vidéos, Autres) — les pourcentages et le total au centre correspondent exactement à ce que vous retrouverez en filtrant la page Documents par type.',
          ),
        ],
      ),
      ArticleDocumentation(
        id: 'dashboard-listes',
        titre: 'Les listes',
        resume: 'Les tableaux et listes en bas du tableau de bord.',
        etapes: [
          EtapeDocumentation(
            titre: "Pipeline d'affaires",
            privilege: 'client.pipeline',
            texte:
                "Liste vos projets avec leur statut actuel, leur prochaine étape et, quand ils sont synchronisés avec CNX ONE, l'avancement de leurs sprints (ex. « 2/3 »). L'œil ouvre la fiche du projet.",
          ),
          EtapeDocumentation(
            titre: 'Activités récentes',
            texte:
                'Les 8 derniers éléments créés (requêtes, documents, annonces, projets), avec leur auteur et un horodatage relatif (« il y a 18 h »).',
          ),
          EtapeDocumentation(
            titre: 'Requêtes récentes',
            privilege: 'client.support',
            texte:
                'Vos 6 dernières requêtes (ticket, sujet, demandeur, statut, date), avec un lien « Voir tout » vers la page Requêtes complète.',
          ),
        ],
      ),
    ],
  ),
  ModuleDocumentation(
    id: 'support',
    libelle: 'Requêtes',
    icone: Icons.chat_bubble_outline_rounded,
    categorie: 'Pilotage',
    ordre: 3,
    description:
        'Vos échanges avec CNX 4.0 et votre entreprise : créer une requête, la suivre et y répondre, selon les droits de votre rôle.',
    articles: [
      ArticleDocumentation(
        id: 'support-creer',
        titre: 'Créer une requête',
        resume: 'Le formulaire « Nouvelle requête », de la catégorie à l’envoi.',
        etapes: [
          EtapeDocumentation(
            titre: 'Ouvrir le formulaire',
            privilege: 'client.support.create',
            texte:
                "Cliquez sur le bouton vert « Nouvelle requête » en haut de la page Requêtes. Le formulaire s'ouvre sur le côté, sans quitter la page.",
          ),
          EtapeDocumentation(
            titre: 'Catégorie et type',
            privilege: 'client.support.create',
            texte:
                "Choisissez d'abord une catégorie : Domaines de capacités, Plateformes digitales ou Classique. La liste « Type de requête » reste bloquée tant que la catégorie n'est pas choisie.",
          ),
          EtapeDocumentation(
            titre: 'Priorité',
            privilege: 'client.support.create',
            texte: 'Indiquez le niveau de priorité : Urgente, Haute, Moyenne ou Faible.',
          ),
          EtapeDocumentation(
            titre: 'Objet',
            privilege: 'client.support.create',
            texte: "Donnez un titre court : c'est lui qui identifie la requête dans vos listes.",
          ),
          EtapeDocumentation(
            titre: 'Contenu',
            privilege: 'client.support.create',
            texte:
                'Choisissez « Description » pour un message libre ou « Lettre formelle » pour un courrier, puis rédigez votre demande.',
          ),
          EtapeDocumentation(
            titre: 'Pièces jointes',
            privilege: 'client.support.create.attach',
            texte:
                'Joignez vos fichiers depuis le Drive ou importez-les depuis votre appareil, jusqu’à 50 Mo par fichier.',
          ),
          EtapeDocumentation(
            titre: 'Soumettre',
            privilege: 'client.support.create',
            texte:
                "Le bouton « Soumettre » s'active quand le type, la priorité et l'objet sont renseignés. « Annuler » ferme le formulaire sans rien envoyer.",
          ),
        ],
      ),
      ArticleDocumentation(
        id: 'support-suivre',
        titre: 'Suivre ses requêtes',
        resume: 'Les onglets, les filtres et les trois vues de la page Requêtes.',
        etapes: [
          EtapeDocumentation(
            titre: 'Les onglets',
            privilege: 'client.support.submitted',
            texte:
                'Requêtes soumises : celles que vous avez envoyées. Requêtes reçues : celles qui vous sont adressées. Requêtes en attente : celles qui attendent un traitement. Requêtes CNXONE : celles qui viennent de CNX ONE. Vous ne voyez que les onglets ouverts à votre rôle.',
          ),
          EtapeDocumentation(
            titre: 'Les filtres',
            privilege: 'client.support.submitted',
            texte: 'Filtrez la liste par statut, par type et par priorité.',
          ),
          EtapeDocumentation(
            titre: 'Vue Messagerie',
            privilege: 'client.support.messages',
            texte:
                'La liste à gauche, la conversation à droite : cliquez sur une requête pour lire ses échanges.',
          ),
          EtapeDocumentation(
            titre: 'Vue Table',
            privilege: 'client.support.submitted',
            texte:
                'Toutes les requêtes en lignes : numéro, sujet, priorité, date de soumission, type, affaire, statut et action.',
          ),
          EtapeDocumentation(
            titre: 'Vue Kanban',
            privilege: 'client.support.submitted',
            texte: "Une colonne par statut, pour voir d'un coup d'œil où en sont vos requêtes.",
          ),
        ],
      ),
      ArticleDocumentation(
        id: 'support-statuts',
        titre: "Comprendre les statuts d'une requête",
        resume: 'En attente, Approuvé, Rejeté, Annulé, Traité.',
        etapes: [
          EtapeDocumentation(
            titre: 'En attente',
            privilege: 'client.support',
            texte: 'La requête a été envoyée et attend une décision.',
          ),
          EtapeDocumentation(
            titre: 'Approuvé',
            privilege: 'client.support',
            texte: 'La requête a été acceptée et peut être prise en charge.',
          ),
          EtapeDocumentation(
            titre: 'Rejeté',
            privilege: 'client.support',
            texte: "La requête n'a pas été acceptée.",
          ),
          EtapeDocumentation(
            titre: 'Annulé',
            privilege: 'client.support',
            texte:
                'La requête a été retirée avant son traitement. Si votre rôle le permet, vous pouvez annuler vos propres requêtes depuis la colonne Action.',
          ),
          EtapeDocumentation(
            titre: 'Traité',
            privilege: 'client.support',
            texte: 'La requête est terminée. Si votre rôle le permet, vous pouvez la noter.',
          ),
        ],
      ),
    ],
  ),
  ModuleDocumentation(
    id: 'rendez-vous-client',
    libelle: 'Rendez-vous',
    icone: Icons.event_outlined,
    categorie: 'Pilotage',
    ordre: 4,
    description:
        'Consulter vos rendez-vous avec CNX 4.0 et, selon votre rôle, en prendre de nouveaux.',
    articles: [
      ArticleDocumentation(
        id: 'rdv-consulter',
        titre: 'Consulter ses rendez-vous',
        resume: 'Les vues Calendrier et Liste, les filtres et la synchronisation Google.',
        etapes: [
          EtapeDocumentation(
            titre: 'Filtrer',
            privilege: 'client.appointments',
            texte:
                "Choisissez la période (Toutes les dates, Aujourd'hui, À venir, Passés) et le statut. « À venir » garde aussi le rendez-vous en cours, pour pouvoir le rejoindre.",
          ),
          EtapeDocumentation(
            titre: 'Calendrier ou Liste',
            privilege: 'client.appointments',
            texte: 'Basculez entre le calendrier du mois et une liste de vos rendez-vous.',
          ),
          EtapeDocumentation(
            titre: 'Google Calendar',
            privilege: 'client.appointments.calendar-sync',
            texte:
                'Connectez votre compte Google pour retrouver vos rendez-vous dans votre agenda et pouvoir choisir Google Meet.',
          ),
          EtapeDocumentation(
            titre: 'Rejoindre un rendez-vous en ligne',
            privilege: 'client.appointments.detail.join',
            texte:
                "Le bouton « Rejoindre » apparaît pour un rendez-vous en ligne confirmé, de l'heure de début jusqu'à la fin.",
          ),
        ],
      ),
      ArticleDocumentation(
        id: 'rdv-prendre',
        titre: 'Prendre un rendez-vous',
        resume: 'Le formulaire, du titre au créneau.',
        etapes: [
          EtapeDocumentation(
            titre: 'Ouvrir le formulaire',
            privilege: 'client.appointments.request',
            texte: 'Cliquez sur « Prendre un rendez-vous » en haut de la page.',
          ),
          EtapeDocumentation(
            titre: 'Titre et description',
            privilege: 'client.appointments.request',
            texte:
                "Donnez un titre au rendez-vous. La description et l'image de couverture sont facultatives.",
          ),
          EtapeDocumentation(
            titre: 'Lieu',
            privilege: 'client.appointments.request',
            texte:
                'Choisissez « En ligne » ou « Présentiel ». En ligne, la visioconférence CNX-LINK est proposée ; Google Meet devient disponible une fois Google Calendar connecté.',
          ),
          EtapeDocumentation(
            titre: 'Créneau',
            privilege: 'client.appointments.request',
            texte:
                'Choisissez un jour, puis un horaire parmi les créneaux ouverts. Les flèches changent de période.',
          ),
          EtapeDocumentation(
            titre: 'Rappels et envoi',
            privilege: 'client.appointments.request',
            texte:
                "Choisissez quand recevoir un rappel par e-mail, puis cliquez sur « Demander ce rendez-vous ». La demande reste « en attente d'approbation par le cabinet » jusqu'à sa confirmation.",
          ),
          EtapeDocumentation(
            titre: 'Depuis un projet',
            privilege: 'client.pipeline.appointments.book',
            texte:
                "L'onglet Rendez-vous d'une fiche projet propose la même prise de rendez-vous, rattachée à ce projet.",
          ),
        ],
      ),
      ArticleDocumentation(
        id: 'rdv-suivre',
        titre: 'Suivre, reporter ou annuler',
        resume: "Le détail d'un rendez-vous, sa date à changer et votre réponse aux invitations.",
        etapes: [
          EtapeDocumentation(
            titre: "Le détail d'un rendez-vous",
            privilege: 'client.appointments.detail',
            texte:
                'Touchez un rendez-vous dans le calendrier ou la liste : son statut, sa date, son lieu, son organisateur et la réponse de chaque invité.',
          ),
          EtapeDocumentation(
            titre: 'Reporter',
            privilege: 'client.appointments.detail.manage',
            texte:
                'Pour un rendez-vous que vous organisez, « Reporter » propose les créneaux ouverts : choisissez-en un, puis « Confirmer le report ». Les invités sont prévenus.',
          ),
          EtapeDocumentation(
            titre: 'Annuler',
            privilege: 'client.appointments.detail.manage',
            texte: '« Annuler » demande une raison, transmise au cabinet et aux invités.',
          ),
          EtapeDocumentation(
            titre: 'Répondre à une invitation',
            privilege: 'client.appointments.detail.respond',
            texte:
                "Invité à un rendez-vous, indiquez « Je participe » ou « Je ne pourrai pas venir ». Quand le cabinet fixe la date de votre demande, c'est votre acceptation qui confirme le rendez-vous.",
          ),
        ],
      ),
    ],
  ),
  ModuleDocumentation(
    id: 'projets-client',
    libelle: "Pipeline d'affaires",
    icone: Icons.view_kanban_outlined,
    categorie: 'Pilotage',
    ordre: 2,
    description:
        "Vos affaires avec CNX 4.0, de l'opportunité au projet. Seules les affaires auxquelles vous êtes rattaché apparaissent.",
    articles: [
      ArticleDocumentation(
        id: 'projets-pipeline',
        titre: 'Parcourir le Pipeline',
        resume: 'Les étapes, les filtres et les vues.',
        etapes: [
          EtapeDocumentation(
            titre: 'Opportunité, Offre, Projet',
            privilege: 'client.pipeline',
            texte:
                "Chaque onglet correspond à une étape de l'affaire, avec son compteur. Vous ne voyez que les étapes ouvertes à votre rôle.",
          ),
          EtapeDocumentation(
            titre: 'Rechercher et filtrer',
            privilege: 'client.pipeline',
            texte:
                'Cherchez par projet, client ou membre, filtrez par priorité et par catégorie, puis choisissez la vue Grille ou Tableau. « Réinitialiser » retire les filtres.',
          ),
          EtapeDocumentation(
            titre: 'Les pastilles de statut',
            privilege: 'client.pipeline.projects',
            texte:
                'Tous, En cours, Initialisation, En réalisation, Clôturé, REX. « En cours » regroupe Initialisation et En réalisation.',
          ),
          EtapeDocumentation(
            titre: 'Les opportunités',
            privilege: 'client.pipeline.opportunities',
            texte: 'Une opportunité est une affaire au tout début, avant toute offre.',
          ),
          EtapeDocumentation(
            titre: 'Les offres',
            privilege: 'client.pipeline.offers',
            texte:
                "L'offre correspond à l'étape d'évaluation : CNX 4.0 vous propose une solution. Si votre rôle le permet, vous pouvez la valider.",
          ),
        ],
      ),
      ArticleDocumentation(
        id: 'projets-fiche',
        titre: 'La fiche projet',
        resume: 'Les onglets de la fiche : ce que vous y trouvez, selon votre rôle.',
        etapes: [
          EtapeDocumentation(
            titre: 'Informations générales',
            privilege: 'client.pipeline.general',
            texte:
                "L'avancement global, les chiffres clés, le client, le type de projet, le délai et les personnes assignées, côté entreprise et côté CNX 4.0. Le budget n'apparaît que si votre rôle y a droit.",
          ),
          EtapeDocumentation(
            titre: "Cycle d'affaire",
            privilege: 'client.pipeline.cycle',
            texte:
                'Une frise de six étapes : Opportunité, Évaluation, Initialisation, Réalisation, Clôturé, Rex. Les étapes franchies sont en vert, avec leur date.',
          ),
          EtapeDocumentation(
            titre: 'Documents Généraux',
            privilege: 'client.pipeline.documents',
            texte:
                'Les fichiers du projet, en liste ou par catégorie, avec leur format, leur taille et leur date. Selon votre rôle, vous pouvez les prévisualiser, les télécharger et en déposer de nouveaux.',
          ),
          EtapeDocumentation(
            titre: 'Rendez-vous',
            privilege: 'client.pipeline.appointments',
            texte:
                "Les rendez-vous liés au projet et, si votre rôle le permet, la réservation d'un créneau.",
          ),
          EtapeDocumentation(
            titre: 'Échanges',
            privilege: 'client.pipeline.exchanges',
            texte:
                'La discussion du projet avec son équipe. Selon votre rôle, vous pouvez écrire, joindre un fichier et mentionner un membre avec @, ou seulement suivre les échanges : pour y participer, adressez-vous au responsable de votre entreprise.',
          ),
          EtapeDocumentation(
            titre: 'Phases & sprints et Tâches',
            privilege: 'client.pipeline.phases',
            texte:
                'Ces deux onglets détaillent le déroulement du projet quand des phases et des tâches ont été définies. Ils restent vides sinon.',
          ),
        ],
      ),
    ],
  ),
  ModuleDocumentation(
    id: 'documents-client',
    libelle: 'Documents',
    icone: Icons.description_outlined,
    categorie: 'Pilotage',
    ordre: 5,
    description:
        'Les fichiers de vos affaires et de vos échanges, rangés automatiquement. Vous ne voyez que les espaces ouverts à votre rôle.',
    articles: [
      ArticleDocumentation(
        id: 'documents-dossiers',
        titre: 'Trouver un document',
        resume: "L'espace de votre entreprise, dossier par dossier.",
        etapes: [
          EtapeDocumentation(
            titre: 'Les dossiers',
            privilege: 'client.documents.spaces',
            texte:
                'Votre entreprise a son espace. Selon votre rôle, il contient les dossiers Opportunités, Offres et Projets, ainsi que le dossier Autres pour les fichiers des Requêtes, des Rendez-vous et des Annonces.',
          ),
          EtapeDocumentation(
            titre: 'Un dossier par projet',
            privilege: 'client.documents.spaces.pipeline',
            texte:
                'Le dossier Projets contient un dossier par projet. Le chemin en haut de page permet de remonter.',
          ),
          EtapeDocumentation(
            titre: 'Consulter et télécharger',
            privilege: 'client.documents.download',
            texte: 'Ouvrez un dossier pour prévisualiser ou télécharger ses fichiers.',
          ),
        ],
      ),
    ],
  ),
  ModuleDocumentation(
    id: 'annonces',
    libelle: 'Annonces',
    icone: Icons.newspaper_outlined,
    categorie: 'Pilotage',
    ordre: 6,
    description: "Le fil d'actualité du réseau CNX 4.0 : nouveautés, communications et événements.",
    articles: [
      ArticleDocumentation(
        id: 'annonces-fil',
        titre: 'Suivre le fil des annonces',
        resume: 'Filtrer, lire, réagir et commenter.',
        etapes: [
          EtapeDocumentation(
            titre: 'Filtrer le fil',
            privilege: 'client.announcements',
            texte:
                'Triez par ancienneté, filtrez par type et par dates. « Réinitialiser les filtres » revient au fil complet.',
          ),
          EtapeDocumentation(
            titre: 'Lire une annonce',
            privilege: 'client.announcements.detail',
            texte:
                "Chaque carte affiche l'auteur, la date et le contenu. Cliquez dessus pour lire l'annonce en entier.",
          ),
          EtapeDocumentation(
            titre: 'Réagir et commenter',
            privilege: 'client.announcements.comments',
            texte:
                "Sous l'annonce, réagissez ou écrivez un commentaire. Le chiffre indique le nombre de commentaires.",
          ),
        ],
      ),
    ],
  ),
  ModuleDocumentation(
    id: 'brand-client',
    libelle: 'CNX Brand',
    icone: Icons.photo_library_outlined,
    categorie: 'Pilotage',
    ordre: 7,
    description: 'Les brochures et visuels officiels CNX, prêts à être consultés et téléchargés.',
    articles: [
      ArticleDocumentation(
        id: 'brand-ressources',
        titre: 'Trouver une ressource',
        resume: 'Les ressources mises en avant, puis rechercher, filtrer, ouvrir et télécharger.',
        etapes: [
          EtapeDocumentation(
            titre: 'Mis en avant',
            privilege: 'client.brand',
            texte:
                'En tête de page, les derniers supports à connaître, marqués « En avant ». Le badge « Nouveau » disparaît dès que vous en ouvrez ou téléchargez un.',
          ),
          EtapeDocumentation(
            titre: 'Rechercher et filtrer',
            privilege: 'client.brand',
            texte: 'Cherchez une ressource par son nom ou filtrez par catégorie.',
          ),
          EtapeDocumentation(
            titre: 'Consulter une ressource',
            privilege: 'client.brand',
            texte:
                "Chaque carte indique le nom, le poids et l'auteur de la ressource. Le bouton « Aperçu » l'ouvre ; vous pouvez aussi la télécharger.",
          ),
        ],
      ),
    ],
  ),
  ModuleDocumentation(
    id: 'profil-client',
    libelle: 'Profil',
    icone: Icons.account_circle_outlined,
    categorie: 'Compte',
    ordre: 8,
    description: 'Vos informations personnelles, votre photo et votre mot de passe.',
    articles: [
      ArticleDocumentation(
        id: 'profil-infos',
        titre: 'Modifier son profil',
        resume: 'La carte de synthèse, le formulaire et le mot de passe.',
        etapes: [
          EtapeDocumentation(
            titre: 'La carte de synthèse',
            texte:
                "Votre photo, votre fonction, votre organisation, vos coordonnées et vos compteurs. « Profil complété » indique ce qu'il reste à renseigner. L'icône appareil photo change votre photo.",
          ),
          EtapeDocumentation(
            titre: 'Le formulaire',
            texte:
                "Le prénom, le nom et la fonction sont obligatoires. L'organisation et l'e-mail ne se modifient pas ici : l'adresse e-mail se change dans Paramètres.",
          ),
          EtapeDocumentation(
            titre: 'Enregistrer',
            texte:
                "« Mettre à jour » enregistre vos changements. Le bouton reste inactif tant que rien n'a changé.",
          ),
          EtapeDocumentation(
            titre: 'Mot de passe',
            texte: '« Changer le mot de passe » est disponible ici et dans Paramètres.',
          ),
        ],
      ),
    ],
  ),
  ModuleDocumentation(
    id: 'parametres-client',
    libelle: 'Paramètres',
    icone: Icons.settings_outlined,
    categorie: 'Compte',
    ordre: 9,
    description: 'Vos notifications et la sécurité de votre compte.',
    articles: [
      ArticleDocumentation(
        id: 'parametres-notifications-securite',
        titre: 'Notifications et sécurité',
        resume: 'Notifications, mot de passe, adresse e-mail et double authentification.',
        etapes: [
          EtapeDocumentation(
            titre: 'Notifications',
            texte:
                'Activez ou coupez les notifications push et les notifications par e-mail : messages de projet, requêtes, rendez-vous et mises à jour importantes.',
          ),
          EtapeDocumentation(
            titre: 'Mot de passe et adresse e-mail',
            texte:
                "Les boutons « Changer le mot de passe » et « Changer l'email » lancent chaque modification.",
          ),
          EtapeDocumentation(
            titre: 'Authentification à deux facteurs',
            texte: 'Ajoutez un code à usage unique à votre connexion avec le bouton « Activer ».',
          ),
        ],
      ),
      ArticleDocumentation(
        id: 'parametres-equipe',
        titre: 'Mon équipe',
        resume: 'Les membres de votre entreprise, quand votre rôle les gère.',
        etapes: [
          EtapeDocumentation(
            titre: 'Les membres et leur rôle',
            permission: 'client.members.manage',
            texte:
                "L'onglet « Mon équipe » n'apparaît que si votre rôle gère les membres de votre entreprise : vous y retrouvez chaque membre et son rôle, et vous invitez un nouveau membre. Les rôles eux-mêmes sont définis par CNX 4.0.",
          ),
        ],
      ),
    ],
  ),
  ModuleDocumentation(
    id: 'cnxone-client',
    libelle: 'CNX ONE',
    icone: Icons.extension_outlined,
    categorie: 'Compte',
    ordre: 10,
    description: 'La plateforme CNX ONE (Capability Operating System) et vos modules installés.',
    articles: [
      ArticleDocumentation(
        id: 'cnxone-acces',
        titre: 'Accéder à CNX ONE',
        resume: "Un accès à accorder par un administrateur, puis un clic pour l'ouvrir.",
        etapes: [
          EtapeDocumentation(
            titre: "Demander l'accès",
            texte:
                "Depuis la carte CNX ONE de Mes demandes ou le menu profil, tant que l'accès n'est pas accordé, seul « Demander l'accès » est proposé — cela crée une requête que CNX 4.0 traite comme les autres.",
          ),
          EtapeDocumentation(
            titre: 'Ouvrir',
            texte:
                "Une fois l'accès accordé par un administrateur, le bouton « Ouvrir »/« Ouvrir CNXONE » vous connecte directement, dans un nouvel onglet, sans ressaisir vos identifiants (authentification unique) — l'onglet s'ouvre immédiatement, l'URL réelle se charge ensuite dedans.",
          ),
          EtapeDocumentation(
            titre: 'Accès rapide depuis le menu profil',
            texte:
                "Le bouton « Ouvrir CNXONE » du menu profil (en bas de la Sidebar, sous votre nom) offre le même accès direct que la carte de Mes demandes, disponible depuis n'importe quelle page de CNX-LINK — c'est aussi là que se trouve le lien vers ce Centre d'aide.",
          ),
        ],
      ),
      ArticleDocumentation(
        id: 'cnxone-modules',
        titre: 'Mes modules CNX ONE',
        resume: 'La liste des modules installés sur votre espace CNX ONE.',
        etapes: [
          EtapeDocumentation(
            titre: 'Où la trouver',
            texte:
                "Sur votre profil et sur le détail de la plateforme CNX ONE dans Mes demandes, une fois l'accès actif — la carte CNX ONE affiche déjà un aperçu des portées disponibles (Processus, Données, Agents IA).",
          ),
          EtapeDocumentation(
            titre: "Si rien ne s'affiche",
            texte:
                "Un bouton « Réessayer » permet de relancer la synchronisation si votre espace CNX ONE n'est pas encore relié ou si la liste des modules ne s'est pas chargée correctement.",
          ),
        ],
      ),
    ],
  ),
];
