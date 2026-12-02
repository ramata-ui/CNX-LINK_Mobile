import 'package:flutter/material.dart';

import '../../noyau/navigation/routes.dart';
import 'modeles_visite.dart';

// Parcours de prise en main, repris du site (utilitaires/visites.ts, espace
// utilisateur) avec ses textes « téléphone ». Adaptation mobile : les modules
// principaux sont dans la barre du bas, les autres dans le menu ☰ ; la
// recherche globale et les vues Table/Kanban du site n'existent pas ici.
// Une étape n'est montrée que si le compte a le droit et que sa cible est à
// l'écran : un bloc absent est sauté de lui-même.

// Descriptions des modules, les mêmes que le centre d'aide.
abstract final class _Doc {
  static const tableauDeBord =
      "Une vue chiffrée de votre activité. Vous n'y voyez que les blocs des modules ouverts à votre rôle.";
  static const mesDemandes =
      'Les domaines de capacités et les plateformes digitales de CNX 4.0 : suivre où en est votre entreprise, et adresser une demande.';
  static const pipeline =
      "Vos affaires avec CNX 4.0, de l'opportunité au projet. Seules les affaires auxquelles vous êtes rattaché apparaissent.";
  static const requetes =
      'Vos échanges avec CNX 4.0 et votre entreprise : créer une requête, la suivre et y répondre, selon les droits de votre rôle.';
  static const rendezVous =
      'Consulter vos rendez-vous avec CNX 4.0 et, selon votre rôle, en prendre de nouveaux.';
  static const documents =
      'Les fichiers de vos affaires et de vos échanges, rangés automatiquement. Vous ne voyez que les espaces ouverts à votre rôle.';
  static const annonces =
      "Le fil d'actualité du réseau CNX 4.0 : nouveautés, communications et événements.";
  static const cnxBrand =
      'Les brochures et visuels officiels CNX, prêts à être consultés et téléchargés.';
  static const profil = 'Vos informations personnelles, votre photo et votre mot de passe.';
  static const parametres = 'Vos notifications et la sécurité de votre compte.';
}

EtapeVisite _onglet(String id, String titre, String texte, [String? privilege]) =>
    EtapeVisite(id: id, cible: 'onglet-$id', titre: titre, texte: texte, privilege: privilege);

EtapeVisite _menu(String id, String titre, String texte, [String? privilege]) => EtapeVisite(
  id: id,
  cible: 'menu-$id',
  titre: titre,
  texte: texte,
  privilege: privilege,
  dansMenu: true,
);

const idVisiteAccueil = 'bienvenue-client';

final listeVisites = <VisiteGuidee>[
  VisiteGuidee(
    id: idVisiteAccueil,
    nature: NatureVisite.accueil,
    titre: 'Visite de votre espace',
    resume: 'Chaque module de votre espace, en quelques minutes.',
    etapes: [
      const EtapeVisite(
        id: 'barre',
        cible: 'barre-bas',
        titre: 'Vos modules principaux',
        texte:
            'Les modules que vous utilisez le plus sont en bas de l’écran. Touchez-en un pour l’ouvrir.',
        centrerSiAbsente: true,
      ),
      const EtapeVisite(
        id: 'menu',
        cible: 'bouton-menu',
        titre: 'Les autres modules',
        texte:
            'Ce bouton ouvre le menu des autres modules. Vous n’y voyez que ceux que votre rôle vous ouvre.',
        centrerSiAbsente: true,
      ),
      _onglet('accueil', 'Tableau de bord', _Doc.tableauDeBord, 'client.dashboard'),
      _menu('mes-demandes', 'Mes demandes', _Doc.mesDemandes, 'client.home'),
      _onglet('pipeline', 'Pipeline d’affaires', _Doc.pipeline, 'client.pipeline'),
      _menu('requetes', 'Requêtes', _Doc.requetes, 'client.support'),
      _onglet('rendez-vous', 'Rendez-vous', _Doc.rendezVous, 'client.appointments'),
      _onglet('documents', 'Documents', _Doc.documents, 'client.documents'),
      _menu('annonces', 'Annonces', _Doc.annonces, 'client.announcements'),
      _menu('cnx-brand', 'CNX Brand', _Doc.cnxBrand, 'client.brand'),
      _onglet('profil', 'Profil', _Doc.profil),
      _menu('parametres', 'Paramètres', _Doc.parametres),
      const EtapeVisite(
        id: 'visites-guidees',
        cible: 'menu-visites-guidees',
        dansMenu: true,
        centrerSiAbsente: true,
        titre: 'Revoir une visite guidée',
        texte:
            'Cette visite et le guide de chaque écran restent disponibles. Touchez ce menu, puis « Visites guidées ».',
      ),
    ],
  ),
  const VisiteGuidee(
    id: 'tableau-de-bord-client',
    nature: NatureVisite.module,
    titre: 'Tableau de bord',
    resume: _Doc.tableauDeBord,
    chemin: Routes.tableauDeBord,
    privilege: 'client.dashboard',
    etapes: [
      EtapeVisite(
        id: 'indicateurs',
        cible: 'tableau-indicateurs',
        titre: 'Les indicateurs clés',
        texte:
            'Une carte par module ouvert à votre rôle. Touchez une carte : le module s’ouvre, déjà filtré sur ce qu’elle compte.',
      ),
      EtapeVisite(
        id: 'pipeline',
        cible: 'tableau-pipeline',
        privilege: 'client.pipeline',
        titre: 'Pipeline d’affaires',
        texte:
            'Vos projets, avec leur statut et leur prochaine étape. Touchez un projet pour ouvrir sa fiche.',
      ),
      EtapeVisite(
        id: 'activite',
        cible: 'tableau-graphiques',
        titre: 'Les graphiques',
        texte:
            'L’activité du réseau, en semaine ou en mois, et la répartition de vos requêtes par statut.',
      ),
      EtapeVisite(
        id: 'fil',
        cible: 'tableau-activite',
        titre: 'Les dernières nouveautés',
        texte:
            'Les derniers éléments créés et vos dernières requêtes. « Voir tout » ouvre la liste complète.',
      ),
    ],
  ),
  const VisiteGuidee(
    id: 'mes-demandes-client',
    nature: NatureVisite.module,
    titre: 'Mes demandes',
    resume: _Doc.mesDemandes,
    chemin: Routes.mesDemandes,
    privilege: 'client.home',
    etapes: [
      EtapeVisite(
        id: 'onglets',
        cible: 'onglets-accueil',
        titre: 'Domaines et plateformes',
        texte:
            'Deux vues : les domaines de capacités et les plateformes digitales. Chaque carte indique où en est votre entreprise ; touchez-la pour voir le détail.',
      ),
      EtapeVisite(
        id: 'nouvelle-requete',
        cible: 'actions-page',
        privilege: 'client.home.request',
        titre: 'Une question précise ?',
        texte: 'Adressez directement une requête à CNX 4.0, sans quitter la page.',
      ),
    ],
  ),
  const VisiteGuidee(
    id: 'requetes-client',
    nature: NatureVisite.module,
    titre: 'Requêtes',
    resume: _Doc.requetes,
    chemin: Routes.requetes,
    privilege: 'client.support',
    etapes: [
      EtapeVisite(
        id: 'onglets',
        cible: 'onglets-requetes',
        titre: 'Vos requêtes, par provenance',
        texte:
            'Soumises : celles que vous avez envoyées. Reçues : celles qui vous sont adressées. En attente : celles qui attendent un traitement. Le chiffre donne leur nombre.',
      ),
      EtapeVisite(
        id: 'creer',
        cible: 'nouvelle-requete',
        privilege: 'client.support.create',
        titre: 'Nouvelle requête',
        texte:
            'Ce bouton ouvre le formulaire de requête : catégorie, type, priorité, objet et pièces jointes.',
      ),
    ],
  ),
  const VisiteGuidee(
    id: 'pipeline-client',
    nature: NatureVisite.module,
    titre: 'Pipeline d’affaires',
    resume: _Doc.pipeline,
    chemin: Routes.pipeline,
    privilege: 'client.pipeline',
    etapes: [
      EtapeVisite(
        id: 'etapes',
        cible: 'etapes-pipeline',
        titre: 'Opportunité, Offre, Projet',
        texte:
            'Une affaire commence en opportunité, devient une offre, puis un projet. Chaque onglet regroupe les affaires d’une étape, avec leur nombre.',
      ),
      EtapeVisite(
        id: 'filtres',
        cible: 'filtres-pipeline',
        titre: 'Rechercher et filtrer',
        texte: 'Cherchez par projet, client ou membre, et filtrez par statut.',
      ),
      EtapeVisite(
        id: 'fiche',
        titre: 'Tout est dans la fiche',
        texte:
            'Ouvrez une affaire pour voir son avancement, son cycle, ses documents, ses rendez-vous et échanger avec son équipe.',
      ),
    ],
  ),
  const VisiteGuidee(
    id: 'rdv-client',
    nature: NatureVisite.module,
    titre: 'Rendez-vous',
    resume: _Doc.rendezVous,
    chemin: Routes.rendezVous,
    privilege: 'client.appointments',
    etapes: [
      EtapeVisite(
        id: 'reserver',
        cible: 'actions-page',
        privilege: 'client.appointments.request',
        titre: 'Prendre un rendez-vous',
        texte:
            'Donnez un titre, choisissez « En ligne » ou « Présentiel », puis un jour et un horaire parmi les créneaux ouverts.',
      ),
      EtapeVisite(
        id: 'jours',
        cible: 'jours-rendez-vous',
        titre: 'Vos jours',
        texte:
            'Touchez un jour pour voir ses rendez-vous. « Voir le mois » ouvre le calendrier complet ; dessous, vos rendez-vous à venir puis l’historique.',
      ),
    ],
  ),
  const VisiteGuidee(
    id: 'documents-client',
    nature: NatureVisite.module,
    titre: 'Documents',
    resume: _Doc.documents,
    chemin: Routes.documents,
    privilege: 'client.documents',
    etapes: [
      EtapeVisite(
        id: 'contenu',
        cible: 'documents-contenu',
        titre: 'Les dossiers',
        texte:
            'Opportunités, Offres et Projets rangent les fichiers de vos affaires ; Autres, ceux des requêtes, rendez-vous et annonces. Ouvrez un dossier pour voir ses fichiers.',
      ),
      EtapeVisite(
        id: 'chemin',
        cible: 'documents-chemin',
        titre: 'Où vous êtes',
        texte: 'Le chemin des dossiers ouverts. Touchez un niveau pour y remonter.',
      ),
    ],
  ),
  const VisiteGuidee(
    id: 'annonces-client',
    nature: NatureVisite.module,
    titre: 'Annonces',
    resume: _Doc.annonces,
    chemin: Routes.annonces,
    privilege: 'client.announcements',
    etapes: [
      EtapeVisite(
        id: 'filtres',
        cible: 'filtres-annonces',
        titre: 'Filtrer le fil',
        texte: 'Triez par ancienneté, filtrez par type et par dates.',
      ),
      EtapeVisite(
        id: 'fil',
        cible: 'fil-annonces',
        titre: 'Lire et réagir',
        texte:
            'Touchez une annonce pour la lire en entier. En dessous, réagissez ou écrivez un commentaire.',
      ),
    ],
  ),
  const VisiteGuidee(
    id: 'cnx-brand-client',
    nature: NatureVisite.module,
    titre: 'CNX Brand',
    resume: _Doc.cnxBrand,
    chemin: Routes.cnxBrand,
    privilege: 'client.brand',
    etapes: [
      EtapeVisite(
        id: 'vitrine',
        cible: 'cnx-brand-vitrine',
        titre: 'Mis en avant',
        texte:
            'Les derniers supports à connaître. Le badge « Nouveau » disparaît dès que vous en ouvrez un.',
      ),
      EtapeVisite(
        id: 'bibliotheque',
        cible: 'cnx-brand-bibliotheque',
        titre: 'Trouver une ressource',
        texte:
            'Cherchez une ressource par son nom ou filtrez par catégorie. Touchez-la pour l’aperçu.',
      ),
    ],
  ),
  const VisiteGuidee(
    id: 'profil-client',
    nature: NatureVisite.module,
    titre: 'Profil',
    resume: _Doc.profil,
    chemin: Routes.profil,
    etapes: [
      EtapeVisite(
        id: 'identite',
        cible: 'profil-identite',
        titre: 'Votre carte de synthèse',
        texte:
            'Votre photo, votre fonction et vos coordonnées. « Profil complété » indique ce qu’il reste à renseigner.',
      ),
      EtapeVisite(
        id: 'actions',
        cible: 'profil-actions',
        titre: 'Vos informations et la sécurité',
        texte:
            'Modifiez vos informations, votre mot de passe et vos préférences depuis ces entrées.',
      ),
    ],
  ),
  const VisiteGuidee(
    id: 'parametres-client',
    nature: NatureVisite.module,
    titre: 'Paramètres',
    resume: _Doc.parametres,
    chemin: Routes.securite,
    etapes: [
      EtapeVisite(
        id: 'notifications',
        cible: 'parametres-notifications',
        titre: 'Notifications',
        texte:
            'Activez ou coupez les notifications push et par e-mail : messages de projet, requêtes, rendez-vous et mises à jour importantes.',
      ),
      EtapeVisite(
        id: 'securite',
        cible: 'parametres-securite',
        titre: 'Sécurité du compte',
        texte:
            '« Changer le mot de passe » et « Changer l’email » lancent chaque modification. « Activer » ajoute un code à usage unique à votre connexion.',
      ),
    ],
  ),
];

// Points forts de l'accueil, selon les droits (comme le site).
typedef PointFort = ({IconData icone, String titre, String texte, String privilege});

const pointsFortsAccueil = <PointFort>[
  (
    icone: Icons.view_kanban_outlined,
    titre: 'Suivre vos affaires',
    texte: 'Opportunités, offres et projets, phase par phase.',
    privilege: 'client.pipeline',
  ),
  (
    icone: Icons.chat_bubble_outline_rounded,
    titre: 'Échanger avec l’équipe',
    texte: 'Requêtes et messagerie, avec le suivi du traitement.',
    privilege: 'client.support',
  ),
  (
    icone: Icons.event_outlined,
    titre: 'Planifier vos réunions',
    texte: 'Créneaux, invitations et visio intégrée.',
    privilege: 'client.appointments',
  ),
  (
    icone: Icons.description_outlined,
    titre: 'Retrouver vos documents',
    texte: 'Tout ce qui est partagé avec votre entreprise.',
    privilege: 'client.documents',
  ),
];
