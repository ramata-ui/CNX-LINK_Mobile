// Chemins de toutes les pages de l'application, d'après les maquettes validées.
abstract final class Routes {
  // Démarrage et accès
  static const demarrage = '/demarrage';
  static const presentation = '/presentation';
  static const connexion = '/connexion';
  static const doubleAuthentification = '/connexion/double-authentification';
  static const motDePasseOublie = '/mot-de-passe-oublie';
  static const demandeAcces = '/demande-acces';

  // Pages légales (Termes et services, Politique de confidentialité), lisibles connecté ou non.
  static const pageLegale = '/legal/:slug';
  static const prefixeLegal = '/legal/';

  static String versPageLegale(String slug) => '$prefixeLegal$slug';

  // Onglets de la barre du bas
  static const tableauDeBord = '/tableau-de-bord';
  static const pipeline = '/pipeline';
  static const rendezVous = '/rendez-vous';
  static const documents = '/documents';
  static const profil = '/profil';

  // Pages ouvertes par-dessus les onglets
  static const ficheProjet = '/pipeline/:id';
  static const prendreRendezVous = '/rendez-vous/nouveau';
  static const historiqueRendezVous = '/rendez-vous/historique';
  static const detailRendezVous = '/rendez-vous/:id';
  static const salleVisio = '/rendez-vous/:id/visio';
  static const requetes = '/requetes';
  static const nouvelleRequete = '/requetes/nouvelle';
  static const conversation = '/requetes/:id';
  static const messagerieRequete = '/requetes/:id/messages';
  static const mesDemandes = '/mes-demandes';
  static const detailDomaine = '/mes-demandes/domaine/:id';
  static const annonces = '/annonces';
  static const detailAnnonce = '/annonces/:id';
  static const notifications = '/notifications';
  static const cnxBrand = '/cnx-brand';
  static const documentation = '/documentation';
  static const moduleDocumentation = '/documentation/:id';
  static const mesInformations = '/profil/informations';
  static const securite = '/profil/securite';
  static const linky = '/linky';

  // ?depuis= : l'écran d'où Linky est ouvert, envoyé avec chaque question.
  static String versLinky(String depuis) =>
      Uri(path: linky, queryParameters: {'depuis': depuis}).toString();

  static String versFicheProjet(Object id) => '/pipeline/$id';

  static String versModuleDocumentation(String id) => '/documentation/$id';

  static String versDetailRendezVous(Object id) => '/rendez-vous/$id';

  static String versSalleVisio(Object id) => '/rendez-vous/$id/visio';

  // ?projet= : demande rattachée à un projet, depuis l'onglet Rendez-vous de sa fiche ;
  // ?referent= : créneaux du référent du projet en priorité.
  static String versPrendreRendezVous({Object? idProjet, Object? idReferent}) => Uri(
    path: prendreRendezVous,
    queryParameters: {
      if (idProjet != null) 'projet': '$idProjet',
      if (idReferent != null) 'referent': '$idReferent',
    },
  ).toString().replaceFirst(RegExp(r'\?$'), '');

  // ?onglet= : onglet ouvert d'office (« attente » depuis la carte du tableau de bord) ;
  // ?recherche= : liste déjà filtrée (l'offre, depuis « Voir la demande » de Mes demandes).
  static String versRequetes({String? onglet, String? recherche}) => Uri(
    path: requetes,
    queryParameters: {
      'onglet': ?onglet,
      if (recherche != null && recherche.isNotEmpty) 'recherche': recherche,
    },
  ).toString().replaceFirst(RegExp(r'\?$'), '');

  // ?etape= : étape ouverte d'office (« projet » depuis la carte « Projets en cours »).
  static String versPipeline({String? etape}) =>
      etape == null ? pipeline : '$pipeline?etape=$etape';

  // ?periode=mois : fil limité au mois en cours (carte « Annonces publiées » du tableau de bord).
  static String versAnnonces({bool moisEnCours = false}) =>
      moisEnCours ? '$annonces?periode=mois' : annonces;

  // ?section=commentaires : la fiche s'ouvre sur les commentaires.
  static String versDetailAnnonce(Object id, {bool commentaires = false}) =>
      commentaires ? '/annonces/$id?section=commentaires' : '/annonces/$id';

  static String versDetailDomaine(Object id) => '/mes-demandes/domaine/$id';

  static String versConversation(Object id) => '/requetes/$id';

  static String versMessagerieRequete(Object id) => '/requetes/$id/messages';

  static String versNouvelleRequete({Object? idProjet}) =>
      idProjet == null ? nouvelleRequete : '$nouvelleRequete?projet=$idProjet';

  // Pages accessibles sans être connecté.
  static const publiques = {
    demarrage,
    presentation,
    connexion,
    doubleAuthentification,
    motDePasseOublie,
    demandeAcces,
  };
}
