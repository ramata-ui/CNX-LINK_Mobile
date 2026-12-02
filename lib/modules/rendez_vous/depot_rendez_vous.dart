import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fournisseurs_noyau.dart';
import 'modeles_rendez_vous.dart';

typedef StatutGoogleAgenda = ({bool connecte, String? email});

// Appels à l'API des rendez-vous, mêmes routes que le site web (fonctionnalites/rendez-vous/api).
class DepotRendezVous {
  const DepotRendezVous(this._dio);

  final Dio _dio;

  // Tous les rendez-vous visibles, toutes pages ; ceux d'un projet sont visibles
  // de tout membre du projet, même non invité.
  Future<Resultat<List<RendezVous>>> rendezVous({int? idProjet}) => appelerApi(() async {
    final tous = <RendezVous>[];
    for (var page = 1; page <= 50; page++) {
      final reponse = await _dio.get<dynamic>(
        '/appointments',
        queryParameters: {'page': page, 'project_id': ?idProjet},
      );
      final corps = reponse.data;
      final pagination = corps is Map ? corps['data'] : null;
      final lot = pagination is Map ? pagination['data'] : pagination;
      if (lot is List) {
        tous.addAll(
          lot.whereType<Map>().map((r) => RendezVous.depuisJson(Map<String, dynamic>.from(r))),
        );
      }
      if (pagination is! Map || pagination['next_page_url'] == null) break;
    }
    return tous..sort((a, b) => a.debut.compareTo(b.debut));
  });

  // La fiche ne renvoie pas toujours ses invités : `invitesConnus` les cherche
  // alors dans la liste des rendez-vous, comme le site web.
  Future<Resultat<RendezVous>> detail(
    int id, {
    Future<List<InviteRendezVous>?> Function(int? idProjet)? invitesConnus,
  }) => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/appointments/$id');
    final json = _objet(reponse.data);
    final projet = json['project'];
    final idProjet = int.tryParse('${json['project_id'] ?? (projet is Map ? projet['id'] : '')}');
    final connus = json['invitees'] is List || invitesConnus == null
        ? null
        : await invitesConnus(idProjet);
    return RendezVous.depuisJson(json, invitesConnus: connus);
  });

  // Annuaire des comptes actifs, comme le site web (rendez-vous/api/annuaire) :
  // toutes les pages de /users, sinon la liste légère /users/options quand
  // l'annuaire est refusé ou vide (compte client). Sert à savoir qui est du
  // cabinet et à nommer les invités et la personne qui a approuvé une demande.
  Future<Resultat<AnnuaireRendezVous>> annuaire() => appelerApi(() async {
    var comptes = <Map>[];
    try {
      for (var page = 1; page <= 20; page++) {
        final corps = (await _dio.get<dynamic>(
          '/users',
          queryParameters: {'is_active': true, 'per_page': 1000, 'page': page},
        )).data;
        final pagination = corps is Map ? corps['data'] : null;
        final liste = pagination is Map ? pagination['data'] : pagination;
        if (liste is List) comptes.addAll(liste.whereType<Map>());
        if (pagination is! Map || pagination['next_page_url'] == null) break;
      }
    } on DioException {
      comptes = [];
    }
    if (comptes.isEmpty) {
      final corps = (await _dio.get<dynamic>('/users/options')).data;
      final liste = corps is List ? corps : (corps is Map ? corps['data'] : null);
      comptes = liste is List ? liste.whereType<Map>().toList() : <Map>[];
    }
    return AnnuaireRendezVous.depuisComptes(comptes);
  });

  // Créneaux réservables entre deux jours (AAAA-MM-JJ, 60 jours au plus), d'un référent si demandé.
  Future<Resultat<List<InstanceCreneau>>> creneaux(
    DateTime du,
    DateTime au, {
    int? idOrganisateur,
  }) => appelerApi(() async {
    String jour(DateTime d) => d.toUtc().toIso8601String().substring(0, 10);
    final reponse = await _dio.get<dynamic>(
      '/appointment-slots/available',
      queryParameters: {'from': jour(du), 'to': jour(au), 'organizer_id': ?idOrganisateur},
    );
    final corps = reponse.data;
    final liste = corps is Map ? corps['data'] : corps;
    return liste is List
        ? liste
              .whereType<Map>()
              .map((c) => InstanceCreneau.depuisJson(Map<String, dynamic>.from(c)))
              .toList()
        : const <InstanceCreneau>[];
  });

  // Demande d'un client sur un créneau, sans invités : le cabinet l'approuve en fixant la date.
  // Sans organisateur, le serveur choisit le référent du créneau ou un membre du cabinet.
  Future<Resultat<RendezVous>> demander({
    required String titre,
    required String description,
    required InstanceCreneau creneau,
    required bool enLigne,
    required String adresse,
    required List<int> rappels,
    String outilVisio = 'livekit',
    int? idProjet,
  }) => appelerApi(() async {
    final reponse = await _dio.post<dynamic>(
      '/appointments',
      data: {
        'title': titre.trim(),
        'description': description.trim().isEmpty ? null : description.trim(),
        'kind': 'client',
        'organizer_id': ?creneau.idOrganisateur,
        'start_at': creneau.debut.toUtc().toIso8601String(),
        'end_at': creneau.fin.toUtc().toIso8601String(),
        'location_type': enLigne ? 'online' : 'physical',
        'physical_address': enLigne ? null : adresse.trim(),
        'online_provider': enLigne ? outilVisio : null,
        'appointment_slot_id': creneau.idCreneau,
        'invitees': <Object>[],
        'reminder_offsets': rappels,
        'project_id': ?idProjet,
      },
    );
    return RendezVous.depuisJson(_objet(reponse.data));
  });

  // GET /google-calendar/status : Google Agenda connecté, et avec quelle adresse.
  Future<Resultat<StatutGoogleAgenda>> statutGoogleAgenda() => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/google-calendar/status');
    final donnees = reponse.data is Map ? (reponse.data as Map)['data'] : null;
    final email = donnees is Map ? donnees['email'] : null;
    return (
      connecte: donnees is Map && donnees['connected'] == true,
      email: email is String && email.isNotEmpty ? email : null,
    );
  });

  // GET /google-calendar/events : relire l'agenda prouve que la connexion
  // répond encore, c'est la « synchronisation » du site web.
  Future<Resultat<void>> relireGoogleAgenda() => appelerApi(() async {
    await _dio.get<dynamic>('/google-calendar/events');
  });

  // GET /google-calendar/disconnect.
  Future<Resultat<void>> deconnecterGoogleAgenda() => appelerApi(() async {
    await _dio.get<dynamic>('/google-calendar/disconnect');
  });

  // GET /google-calendar/connect : adresse Google où connecter l'agenda (l'API ne redirige pas).
  Future<Resultat<String>> adresseConnexionGoogle() => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/google-calendar/connect');
    final donnees = reponse.data is Map ? (reponse.data as Map)['data'] : null;
    final adresse = donnees is Map ? donnees['auth_url'] : null;
    if (adresse is! String || adresse.isEmpty) {
      throw DioException(
        requestOptions: reponse.requestOptions,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: reponse.requestOptions,
          statusCode: 500,
          data: {'message': 'Connexion à Google Calendar impossible pour le moment.'},
        ),
      );
    }
    return adresse;
  });

  // GET /appointments/organizers?kind=client : organisateurs et état de leur
  // Google Agenda (sans lui, pas de lien Google Meet). Identifiant → agenda connecté.
  Future<Resultat<Map<int, bool>>> agendasOrganisateurs() => appelerApi(() async {
    final reponse = await _dio.get<dynamic>(
      '/appointments/organizers',
      queryParameters: {'kind': 'client'},
    );
    final brut = reponse.data;
    final liste = brut is List ? brut : (brut is Map ? brut['data'] : null);
    return {
      if (liste is List)
        for (final o in liste.whereType<Map>())
          if (o['id'] is int) o['id'] as int: o['google_calendar_connected'] == true,
    };
  });

  // Décliner exige une raison.
  Future<Resultat<void>> repondre(int id, int idInvite, {required bool accepte, String? motif}) =>
      appelerApi(() async {
        await _dio.post<dynamic>(
          '/appointments/$id/invitees/$idInvite/respond',
          data: {
            'response_status': accepte ? 'accepted' : 'declined',
            if (!accepte && motif != null && motif.trim().isNotEmpty)
              'decline_reason': motif.trim(),
          },
        );
      });

  Future<Resultat<void>> annuler(int id, {String? motif}) => appelerApi(() async {
    await _dio.post<dynamic>(
      '/appointments/$id/cancel',
      data: {'cancellation_reason': motif != null && motif.trim().isNotEmpty ? motif.trim() : null},
    );
  });

  // Marque un rendez-vous confirmé et commencé comme tenu.
  Future<Resultat<void>> terminer(int id) => appelerApi(() async {
    await _dio.post<dynamic>('/appointments/$id/complete');
  });

  // Jeton de connexion directe au serveur LiveKit : l'API ne relaie jamais le flux.
  Future<Resultat<JetonSalle>> jetonSalle(int id) => appelerApi(() async {
    final reponse = await _dio.post<dynamic>('/appointments/$id/livekit-token');
    final donnees = _objet(reponse.data);
    return JetonSalle(jeton: '${donnees['token'] ?? ''}', adresse: '${donnees['url'] ?? ''}');
  });

  // --- Contrôles de la salle de visio, mêmes routes que le site web. ---

  // POST /appointments/{id}/livekit/mute : coupe la piste micro d'un participant.
  Future<Resultat<void>> couperMicroParticipant(int id, String identite, String idPiste) =>
      appelerApi(() async {
        await _dio.post<dynamic>(
          '/appointments/$id/livekit/mute',
          data: {'participant_identity': identite, 'track_sid': idPiste, 'muted': true},
        );
      });

  // POST /appointments/{id}/livekit/remove-participant.
  Future<Resultat<void>> retirerParticipant(int id, String identite) => appelerApi(() async {
    await _dio.post<dynamic>(
      '/appointments/$id/livekit/remove-participant',
      data: {'participant_identity': identite},
    );
  });

  // POST /appointments/{id}/livekit/delegate-host : null reprend les droits.
  Future<Resultat<void>> deleguerAnimation(int id, int? idUtilisateur) => appelerApi(() async {
    await _dio.post<dynamic>(
      '/appointments/$id/livekit/delegate-host',
      data: {'user_id': idUtilisateur},
    );
  });

  // POST /appointments/{id}/livekit/end : ferme la salle pour tout le monde.
  Future<Resultat<void>> terminerPourTous(int id) => appelerApi(() async {
    await _dio.post<dynamic>('/appointments/$id/livekit/end');
  });

  // POST /appointments/{id}/livekit/recording/start. Un 409 veut dire qu'un
  // enregistrement tourne déjà ; 403 et 500 ont leur message, comme sur le site.
  Future<Resultat<({String? idEnregistrement, bool dejaEnCours})>> demarrerEnregistrement(
    int id,
  ) async {
    try {
      final reponse = await _dio.post<dynamic>('/appointments/$id/livekit/recording/start');
      final egress = _objet(reponse.data)['egress_id'];
      return Succes((idEnregistrement: egress is String ? egress : null, dejaEnCours: false));
    } on DioException catch (erreur) {
      return switch (erreur.response?.statusCode) {
        409 => const Succes((idEnregistrement: null, dejaEnCours: true)),
        403 => const Echec(
          AccesRefuseException(
            "Seul l'organisateur ou un gestionnaire des rendez-vous peut enregistrer la réunion.",
          ),
        ),
        500 => const Echec(
          ServeurException(
            "L'enregistrement n'est pas encore disponible : le stockage des enregistrements n'est pas configuré sur le serveur.",
          ),
        ),
        _ => Echec(convertirErreurDio(erreur)),
      };
    }
  }

  // POST /appointments/{id}/livekit/recording/stop.
  Future<Resultat<void>> arreterEnregistrement(int id, String? idEnregistrement) =>
      appelerApi(() async {
        await _dio.post<dynamic>(
          '/appointments/$id/livekit/recording/stop',
          data: {'egress_id': ?idEnregistrement},
        );
      });

  // POST /appointments/{id}/extend : nouvelle heure de fin (une seule prolongation).
  Future<Resultat<DateTime?>> prolonger(int id, int minutes) => appelerApi(() async {
    final reponse = await _dio.post<dynamic>(
      '/appointments/$id/extend',
      data: {'minutes': minutes},
    );
    final fin = _objet(reponse.data)['end_at'];
    return fin is String ? DateTime.tryParse(fin)?.toLocal() : null;
  });

  // POST /appointments/{id}/invitees : un compte, ou un e-mail externe avec son nom.
  Future<Resultat<void>> ajouterInvite(int id, {int? idUtilisateur, String? email, String? nom}) =>
      appelerApi(() async {
        await _dio.post<dynamic>(
          '/appointments/$id/invitees',
          data: idUtilisateur != null ? {'user_id': idUtilisateur} : {'email': email, 'name': ?nom},
        );
      });

  static Map<String, dynamic> _objet(Object? corps) {
    final donnees = corps is Map && corps['data'] is Map ? corps['data'] : corps;
    return donnees is Map ? Map<String, dynamic>.from(donnees) : const {};
  }
}

final depotRendezVousProvider = Provider<DepotRendezVous>(
  (ref) => DepotRendezVous(ref.read(dioProvider)),
);

// Google Agenda du compte connecté ; en cas d'échec, considéré comme non connecté.
final statutGoogleAgendaProvider = FutureProvider.autoDispose<StatutGoogleAgenda>((ref) async {
  final resultat = await ref.read(depotRendezVousProvider).statutGoogleAgenda();
  return resultat is Succes<StatutGoogleAgenda> ? resultat.donnee : (connecte: false, email: null);
});

final googleAgendaConnecteProvider = FutureProvider.autoDispose<bool>(
  (ref) async => (await ref.watch(statutGoogleAgendaProvider.future)).connecte,
);

// Agendas des organisateurs ; null si la liste est indisponible (pas de blocage alors).
final agendasOrganisateursProvider = FutureProvider.autoDispose<Map<int, bool>?>((ref) async {
  final resultat = await ref.read(depotRendezVousProvider).agendasOrganisateurs();
  return resultat is Succes<Map<int, bool>> ? resultat.donnee : null;
});

final rendezVousProvider = FutureProvider<List<RendezVous>>((ref) async {
  return (await ref.read(depotRendezVousProvider).rendezVous()).deballer();
});

final rendezVousProjetProvider = FutureProvider.family<List<RendezVous>, int>((
  ref,
  idProjet,
) async {
  return (await ref.read(depotRendezVousProvider).rendezVous(idProjet: idProjet)).deballer();
});

final detailRendezVousProvider = FutureProvider.family<RendezVous, int>((ref, id) async {
  // Mes rendez-vous d'abord, puis ceux du projet (visibles de ses membres, même non invités).
  Future<List<InviteRendezVous>?> invitesConnus(int? idProjet) async {
    Future<List<InviteRendezVous>?> chercher(Future<List<RendezVous>> liste) async {
      try {
        return (await liste).where((r) => r.id == id).firstOrNull?.invites;
      } on Object {
        // Liste indisponible : la fiche s'affiche sans invités plutôt que d'échouer.
        return null;
      }
    }

    return await chercher(ref.read(rendezVousProvider.future)) ??
        (idProjet == null
            ? null
            : await chercher(ref.read(rendezVousProjetProvider(idProjet).future)));
  }

  return (await ref.read(depotRendezVousProvider).detail(id, invitesConnus: invitesConnus))
      .deballer();
});

// Un échec (compte sans accès à l'annuaire) laisse les règles se replier sur le créateur.
final annuaireRendezVousProvider = FutureProvider<AnnuaireRendezVous>((ref) async {
  final resultat = await ref.read(depotRendezVousProvider).annuaire();
  return switch (resultat) {
    Succes(:final donnee) => donnee,
    Echec() => AnnuaireRendezVous.vide,
  };
});
