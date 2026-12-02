import '../../noyau/configuration/environnement.dart';

// Rendez-vous et créneaux, tels que renvoyés par GET /appointments,
// GET /appointments/{id} et GET /appointment-slots/available. Mêmes lectures
// que le site web (fonctionnalites/rendez-vous/utilitaires/conversion.ts).

DateTime? _date(Object? valeur) =>
    valeur is String && valeur.isNotEmpty ? DateTime.tryParse(valeur)?.toLocal() : null;

int? _entier(Object? valeur) => valeur is int ? valeur : int.tryParse('${valeur ?? ''}');

String? _texte(Object? valeur) =>
    valeur is String && valeur.trim().isNotEmpty ? valeur.trim() : null;

// pending : pas encore répondu, accepted : participe, declined : ne participera pas.
class InviteRendezVous {
  const InviteRendezVous({
    required this.id,
    required this.reponse,
    this.idUtilisateur,
    this.email,
    this.nom,
    this.motifRefus,
  });

  final int id;
  final String reponse;
  final int? idUtilisateur;
  final String? email;
  final String? nom;
  final String? motifRefus;

  // Un invité avec un compte arrive sans nom ni e-mail : ceux du compte.
  factory InviteRendezVous.depuisJson(Map<String, dynamic> json) {
    final compte = json['user'] is Map ? json['user'] as Map : const {};
    return InviteRendezVous(
      id: _entier(json['id']) ?? 0,
      reponse: _texte(json['response_status']) ?? 'pending',
      idUtilisateur: _entier(json['user_id']),
      email: _texte(json['email']) ?? _texte(compte['email']),
      nom: _texte(json['name']) ?? _texte(compte['full_name']),
      motifRefus: _texte(json['decline_reason']),
    );
  }

  String get nomAffiche => nom ?? email ?? 'Invité';
}

class RendezVous {
  const RendezVous({
    required this.id,
    required this.titre,
    required this.type,
    required this.statut,
    required this.debut,
    required this.fin,
    required this.typeLieu,
    this.description,
    this.idOrganisateur,
    this.idCreateur,
    this.adressePhysique,
    this.outilVisio,
    this.lienGoogleMeet,
    this.adresseCouverture,
    this.motifAnnulation,
    this.idInvitePrincipal,
    this.invites = const [],
    this.nomOrganisateur,
    this.nomCreateur,
    this.emailCreateur,
    this.idProjet,
    this.nomProjet,
    this.approuveLe,
    this.approuvePar,
    this.idCoAnimateur,
    this.estProlonge = false,
  });

  final int id;
  final String titre;
  final String? description;

  // internal ou client (« Externe » à l'affichage).
  final String type;

  // pending, confirmed, cancelled, completed.
  final String statut;
  final DateTime debut;
  final DateTime fin;
  final int? idOrganisateur;
  final int? idCreateur;

  // online ou physical.
  final String typeLieu;
  final String? adressePhysique;

  // livekit (visio CNX-LINK) ou google_meet.
  final String? outilVisio;
  final String? lienGoogleMeet;
  final String? adresseCouverture;
  final String? motifAnnulation;
  final int? idInvitePrincipal;
  final List<InviteRendezVous> invites;
  final String? nomOrganisateur;
  final String? nomCreateur;
  final String? emailCreateur;
  final int? idProjet;
  final String? nomProjet;

  // Demande client dont le cabinet a fixé la date, en attente de l'acceptation du client.
  final DateTime? approuveLe;

  // Membre du cabinet qui a approuvé la demande (`approved_by`), en tête des invités.
  final int? approuvePar;

  // Visio : co-animateur désigné par l'organisateur, et réunion déjà prolongée
  // (une seule prolongation possible).
  final int? idCoAnimateur;
  final bool estProlonge;

  bool get enLigne => typeLieu == 'online';

  InviteRendezVous? get invitePrincipal =>
      invites.where((i) => i.id == idInvitePrincipal).firstOrNull;

  // `invitesConnus` : invités déjà reçus avec la liste, gardés quand la fiche
  // (GET /appointments/{id}) ne renvoie pas `invitees`, comme sur le site web.
  factory RendezVous.depuisJson(
    Map<String, dynamic> json, {
    List<InviteRendezVous>? invitesConnus,
  }) {
    final organisateur = json['organizer'] is Map ? json['organizer'] as Map : const {};
    final createur = json['creator'] is Map ? json['creator'] as Map : const {};
    final projet = json['project'] is Map ? json['project'] as Map : const {};
    final debut = _date(json['start_at']) ?? DateTime.now();
    final couverture = _texte(json['cover_image_path']);
    return RendezVous(
      id: _entier(json['id']) ?? 0,
      titre: _texte(json['title']) ?? 'Rendez-vous',
      description: _texte(json['description']),
      type: _texte(json['kind']) ?? 'client',
      statut: _texte(json['status']) ?? 'pending',
      debut: debut,
      fin: _date(json['end_at']) ?? debut,
      idOrganisateur: _entier(json['organizer_id']),
      idCreateur: _entier(json['created_by']),
      typeLieu: _texte(json['location_type']) ?? 'online',
      adressePhysique: _texte(json['physical_address']),
      outilVisio: _texte(json['online_provider']),
      lienGoogleMeet: _texte(json['google_meet_link']),
      adresseCouverture: couverture == null ? null : Environnement.urlFichier(couverture),
      motifAnnulation: _texte(json['cancellation_reason']),
      idInvitePrincipal: _entier(json['principal_invitee_id']),
      invites: json['invitees'] is List
          ? (json['invitees'] as List)
                .whereType<Map>()
                .map((i) => InviteRendezVous.depuisJson(Map<String, dynamic>.from(i)))
                .toList()
          : (invitesConnus ?? const []),
      nomOrganisateur: _texte(organisateur['full_name']),
      nomCreateur: _texte(createur['full_name']),
      emailCreateur: _texte(createur['email']),
      idProjet: _entier(json['project_id']) ?? _entier(projet['id']),
      nomProjet: _texte(projet['name']),
      approuveLe: _date(json['approved_at']),
      approuvePar: _entier(json['approved_by']),
      idCoAnimateur: _entier(json['delegated_host_user_id']),
      estProlonge: json['was_extended'] == true || json['was_extended'] == 1,
    );
  }
}

// Occurrence datée d'un créneau réservable. Le serveur renvoie de l'UTC réel.
class InstanceCreneau {
  const InstanceCreneau({
    required this.idCreneau,
    required this.debut,
    required this.fin,
    required this.disponible,
    this.idOrganisateur,
  });

  final int idCreneau;
  final DateTime debut;
  final DateTime fin;
  final bool disponible;

  // Référent qui ouvre ce créneau ; null : pool partagé.
  final int? idOrganisateur;

  factory InstanceCreneau.depuisJson(Map<String, dynamic> json) {
    final debut = _date(json['start_at']) ?? DateTime.now();
    return InstanceCreneau(
      idCreneau: _entier(json['slot_id']) ?? 0,
      debut: debut,
      fin: _date(json['end_at']) ?? debut,
      disponible: json['available'] != false,
      idOrganisateur: _entier(json['organizer_id']),
    );
  }
}

// Accès direct au serveur de visio LiveKit (POST /appointments/{id}/livekit-token).
class JetonSalle {
  const JetonSalle({required this.jeton, required this.adresse});

  final String jeton;
  final String adresse;
}

// Personne de l'annuaire : nom et e-mail affichés pour un invité ou un approbateur.
class PersonneAnnuaire {
  const PersonneAnnuaire({
    required this.id,
    required this.nom,
    required this.email,
    required this.estInterne,
  });

  final int id;
  final String nom;
  final String email;
  final bool estInterne;
}

// Annuaire des comptes, lu comme le site web : qui est du cabinet, et le nom de chacun.
class AnnuaireRendezVous {
  const AnnuaireRendezVous({required this.personnes});

  static const vide = AnnuaireRendezVous(personnes: {});

  final Map<int, PersonneAnnuaire> personnes;

  Set<int> get connus => personnes.keys.toSet();
  Set<int> get internes => {
    for (final p in personnes.values)
      if (p.estInterne) p.id,
  };

  // Statuts de gestion du cabinet, quand le compte n'indique pas son audience.
  static const _statutsGestion = {'admin', 'super-admin', 'viewer', 'assistant', 'support', 'tech'};

  factory AnnuaireRendezVous.depuisComptes(List<Map> comptes) {
    final personnes = <int, PersonneAnnuaire>{};
    for (final c in comptes) {
      final id = _entier(c['id']);
      if (id == null) continue;
      final audience = _texte(c['audience']);
      personnes[id] = PersonneAnnuaire(
        id: id,
        nom:
            _texte(c['full_name']) ?? [?_texte(c['first_name']), ?_texte(c['last_name'])].join(' '),
        email: _texte(c['email']) ?? '',
        estInterne:
            audience == 'admin' || (audience == null && _statutsGestion.contains(c['status'])),
      );
    }
    return AnnuaireRendezVous(personnes: personnes);
  }
}
