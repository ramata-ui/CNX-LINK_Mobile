import '../../noyau/configuration/environnement.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';

// Notifications du compte (GET /notifications/user/{id}/paginated), lues et
// formatées comme la cloche du site web (fonctionnalites/notifications).

int? _entier(Object? valeur) => valeur is int ? valeur : int.tryParse('${valeur ?? ''}');

String? _texte(Object? valeur) =>
    valeur is String && valeur.trim().isNotEmpty ? valeur.trim() : null;

// Catégorie calculée par le serveur.
enum CategorieNotification {
  principal('principal', 'Principal'),
  promotions('promotions', 'Promotions'),
  notifications('notifications', 'Notifications');

  const CategorieNotification(this.code, this.libelle);

  final String code;
  final String libelle;
}

class NotificationRecue {
  const NotificationRecue({
    required this.id,
    required this.classe,
    required this.donnees,
    required this.creeLe,
    this.lueLe,
    this.categorie,
  });

  final String id;

  // Nom de la classe de notification, sans l'espace de noms PHP (« NewMessageNotification »).
  final String classe;
  final Map<String, dynamic> donnees;
  final DateTime? creeLe;
  final DateTime? lueLe;
  final CategorieNotification? categorie;

  bool get estLue => lueLe != null;

  NotificationRecue marqueeLue(DateTime quand) => NotificationRecue(
    id: id,
    classe: classe,
    donnees: donnees,
    creeLe: creeLe,
    lueLe: lueLe ?? quand,
    categorie: categorie,
  );

  factory NotificationRecue.depuisJson(Map<String, dynamic> json) {
    final type = json['type'] as String? ?? '';
    final donnees = json['data'];
    return NotificationRecue(
      id: '${json['id'] ?? ''}',
      classe: type.split(r'\').last,
      donnees: donnees is Map ? Map<String, dynamic>.from(donnees) : const {},
      creeLe: DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal(),
      lueLe: DateTime.tryParse(json['read_at'] as String? ?? '')?.toLocal(),
      categorie: CategorieNotification.values.where((c) => c.code == json['category']).firstOrNull,
    );
  }
}

class PageNotifications {
  const PageNotifications({required this.notifications, required this.nonLues});

  final List<NotificationRecue> notifications;

  // Nombre de non lues du compte, répété à l'identique sur chaque page.
  final int nonLues;

  factory PageNotifications.depuisJson(Object? corps) {
    final json = corps is Map ? corps : const {};
    final donnees = json['data'] is Map ? json['data'] as Map : json;
    final liste = donnees['notifications'];
    return PageNotifications(
      notifications: liste is List
          ? liste
                .whereType<Map>()
                .map((n) => NotificationRecue.depuisJson(Map<String, dynamic>.from(n)))
                .toList()
          : const [],
      nonLues: _entier(donnees['unread_count']) ?? 0,
    );
  }
}

// Ce qu'on affiche et où mène un appui. lien : chemin de l'application, adresse
// externe (http…), ou null quand rien de plus précis n'existe sur le téléphone.
class NotificationFormatee {
  const NotificationFormatee({required this.titre, required this.message, this.photo, this.lien});

  final String titre;
  final String message;
  final String? photo;
  final String? lien;
}

// Titre déduit du module concerné quand le serveur n'en envoie pas.
String _titreDeduit(String classe, Map<String, dynamic> d) {
  final requete = RegExp('Request', caseSensitive: false).hasMatch(classe);
  final acces = RegExp('AccessRequest', caseSensitive: false).hasMatch(classe);
  bool contient(String motif) => RegExp(motif, caseSensitive: false).hasMatch(classe);
  if (d['request_id'] != null || d['ticket_number'] != null || (requete && !acces)) {
    final ticket = _texte(d['ticket_number']);
    return ticket == null ? 'Requête' : 'Requête · $ticket';
  }
  if (d['access_request_id'] != null || acces) return "Demande d'accès à CNX ONE";
  if (d['event_id'] != null || contient('Event|Announcement')) {
    final titre = _texte(d['event_title']);
    return titre == null ? 'Annonce' : 'Annonce · $titre';
  }
  if (contient('Task')) return 'Tâche';
  if (contient('Appointment')) return 'Rendez-vous';
  if (d['project_id'] != null || contient('Project|Offer|Opportunit')) {
    final nom = _texte(d['project_name']);
    return nom == null ? 'Projet' : 'Projet · $nom';
  }
  if (d['document_id'] != null || contient('Document')) return 'Document';
  if (d['discussion_id'] != null || contient('Message')) return 'Message';
  if (contient('Comment')) return 'Nouveau commentaire';
  return 'Notification';
}

// Adresse du site web ramenée à l'écran correspondant de l'application.
String? _lienDepuisAdresseWeb(String brut) {
  var chemin = brut.trim();
  if (RegExp(r'^https?://', caseSensitive: false).hasMatch(chemin)) {
    final adresse = Uri.tryParse(chemin);
    if (adresse == null) return chemin;
    // Un autre site reste une adresse externe.
    if (!RegExp(r'^/(dashboard|user)(/|$)').hasMatch(adresse.path)) return chemin;
    chemin = adresse.path;
  }
  final morceaux = chemin.split('?').first.split('/').where((m) => m.isNotEmpty).toList();
  if (morceaux.isEmpty || (morceaux.first != 'user' && morceaux.first != 'dashboard')) return null;
  final module = morceaux.length > 1 ? morceaux[1] : '';
  final id = morceaux.length > 2 ? int.tryParse(morceaux[2]) : null;
  return switch (module) {
    'projets' => id == null ? Routes.pipeline : Routes.versFicheProjet(id),
    'announcements' || 'spots' => id == null ? Routes.annonces : Routes.versDetailAnnonce(id),
    'requests' || 'requetes' => id == null ? Routes.requetes : Routes.versConversation(id),
    'rdv' => id == null ? Routes.rendezVous : Routes.versDetailRendezVous(id),
    'mediatech' => Routes.documents,
    'cnx-brand' => Routes.cnxBrand,
    '' => Routes.tableauDeBord,
    _ => null,
  };
}

// Même ordre que le site web : message de discussion, rendez-vous, requête,
// adresse explicite du serveur, identifiant connu, puis nom de la classe.
NotificationFormatee formaterNotification(NotificationRecue notification) {
  final d = notification.donnees;
  final classe = notification.classe;
  final titreServeur = _texte(d['title']) ?? _texte(d['subject']);
  final titre = titreServeur ?? _titreDeduit(classe, d);
  final message = _texte(d['message']) ?? '';
  NotificationFormatee avec(String? lien, {String? autreTitre}) =>
      NotificationFormatee(titre: autreTitre ?? titre, message: message, lien: lien);

  if (classe == 'NewMessageNotification') {
    final expediteur = _texte(d['sender_name']) ?? 'un membre';
    final contexte = _texte(d['context']);
    final idProjet = _entier(d['project_id']);
    final photo = _texte(d['sender_photo']);
    return NotificationFormatee(
      titre: contexte == null ? 'Message de $expediteur' : '$expediteur dans « $contexte »',
      message: _texte(d['content_preview']) ?? (message.isEmpty ? 'Nouveau message' : message),
      photo: photo == null ? null : Environnement.urlFichier(photo),
      lien: idProjet == null ? null : Routes.versFicheProjet(idProjet),
    );
  }

  final idRendezVous = _entier(d['appointment_id']);
  if (idRendezVous != null) return avec(Routes.versDetailRendezVous(idRendezVous));
  final idRequete = _entier(d['request_id']);
  if (idRequete != null) return avec(Routes.versConversation(idRequete));

  final explicite = _texte(d['url']) ?? _texte(d['action_url']) ?? _texte(d['link']);
  if (explicite != null) {
    final tache = RegExp(r'task_?assigned', caseSensitive: false).hasMatch(classe);
    return avec(
      _lienDepuisAdresseWeb(explicite),
      autreTitre: titreServeur ?? (tache ? 'Tâche assignée' : null),
    );
  }

  final idAnnonce = _entier(d['event_id']);
  if (idAnnonce != null) return avec(Routes.versDetailAnnonce(idAnnonce));
  final idProjet = _entier(d['project_id']);
  if (idProjet != null) return avec(Routes.versFicheProjet(idProjet));
  if (d['ticket_number'] != null) return avec(Routes.requetes);
  if (d['document_id'] != null) return avec(Routes.documents);
  if (RegExp('DocumentShared', caseSensitive: false).hasMatch(classe)) {
    return avec(Routes.documents, autreTitre: titreServeur ?? 'Document partagé');
  }
  if (RegExp('Request', caseSensitive: false).hasMatch(classe) &&
      !RegExp('AccessRequest', caseSensitive: false).hasMatch(classe)) {
    return avec(Routes.requetes);
  }
  return avec(null);
}

// Période d'une notification, pour les intertitres de la liste.
enum PeriodeNotification {
  aujourdhui("Aujourd'hui"),
  hier('Hier'),
  semaine('Cette semaine'),
  plusAncien('Plus ancien');

  const PeriodeNotification(this.libelle);

  final String libelle;
}

DateTime _jour(DateTime moment) => DateTime(moment.year, moment.month, moment.day);

PeriodeNotification periodeNotification(DateTime? creeLe, {DateTime? maintenant}) {
  if (creeLe == null) return PeriodeNotification.plusAncien;
  final ecart = _jour(maintenant ?? DateTime.now()).difference(_jour(creeLe)).inDays;
  if (ecart <= 0) return PeriodeNotification.aujourdhui;
  if (ecart == 1) return PeriodeNotification.hier;
  if (ecart < 7) return PeriodeNotification.semaine;
  return PeriodeNotification.plusAncien;
}

// Notifications des plus récentes aux plus anciennes, rangées par période ;
// les périodes vides sont omises.
List<(PeriodeNotification, List<NotificationRecue>)> grouperParPeriode(
  List<NotificationRecue> liste, {
  DateTime? maintenant,
}) {
  final triees = [...liste]
    ..sort((a, b) => (b.creeLe ?? DateTime(0)).compareTo(a.creeLe ?? DateTime(0)));
  return [
    for (final periode in PeriodeNotification.values)
      if (triees
              .where((n) => periodeNotification(n.creeLe, maintenant: maintenant) == periode)
              .toList()
          case final groupe when groupe.isNotEmpty)
        (periode, groupe),
  ];
}

// Heure sous le texte : relative aujourd'hui, l'heure hier, le jour cette
// semaine, la date complète au-delà.
String momentNotification(DateTime? creeLe) {
  if (creeLe == null) return '';
  return switch (periodeNotification(creeLe)) {
    PeriodeNotification.aujourdhui => FormatCnx.depuis(creeLe),
    PeriodeNotification.hier => FormatCnx.heure(creeLe),
    PeriodeNotification.semaine =>
      '${FormatCnx.jourSansAnnee(creeLe).split(' ').first} à ${FormatCnx.heure(creeLe)}',
    PeriodeNotification.plusAncien =>
      '${FormatCnx.dateLongue(creeLe)} à ${FormatCnx.heure(creeLe)}',
  };
}

// Non lues d'abord, puis des plus récentes aux plus anciennes.
List<NotificationRecue> trierNotifications(List<NotificationRecue> liste) =>
    [...liste]..sort((a, b) {
      if (!a.estLue && b.estLue) return -1;
      if (a.estLue && !b.estLue) return 1;
      return (b.creeLe ?? DateTime(0)).compareTo(a.creeLe ?? DateTime(0));
    });
