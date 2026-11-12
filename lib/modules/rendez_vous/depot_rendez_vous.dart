import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fournisseurs_noyau.dart';
import 'modeles_rendez_vous.dart';

// Appels à l'API des rendez-vous, mêmes routes que le site web (fonctionnalites/rendez-vous/api).
class DepotRendezVous {
  const DepotRendezVous(this._dio);

  final Dio _dio;

  // Tous les rendez-vous visibles, toutes pages ; ceux d'un projet sont visibles
  // de tout membre du projet, même non invité.
  Future<Resultat<List<RendezVous>>> rendezVous({int? idProjet}) => appelerApi(() async {
        final tous = <RendezVous>[];
        for (var page = 1; page <= 50; page++) {
          final reponse = await _dio.get<dynamic>('/appointments', queryParameters: {
            'page': page,
            'project_id': ?idProjet,
          });
          final corps = reponse.data;
          final pagination = corps is Map ? corps['data'] : null;
          final lot = pagination is Map ? pagination['data'] : pagination;
          if (lot is List) {
            tous.addAll(lot.whereType<Map>().map((r) => RendezVous.depuisJson(Map<String, dynamic>.from(r))));
          }
          if (pagination is! Map || pagination['next_page_url'] == null) break;
        }
        return tous..sort((a, b) => a.debut.compareTo(b.debut));
      });

  // La fiche ne renvoie pas toujours ses invités : `invitesConnus` les cherche
  // alors dans la liste des rendez-vous, comme le site web.
  Future<Resultat<RendezVous>> detail(int id, {Future<List<InviteRendezVous>?> Function(int? idProjet)? invitesConnus}) => appelerApi(() async {
        final reponse = await _dio.get<dynamic>('/appointments/$id');
        final json = _objet(reponse.data);
        final projet = json['project'];
        final idProjet = int.tryParse('${json['project_id'] ?? (projet is Map ? projet['id'] : '')}');
        final connus = json['invitees'] is List || invitesConnus == null ? null : await invitesConnus(idProjet);
        return RendezVous.depuisJson(json, invitesConnus: connus);
      });

  // Comptes du cabinet (statuts de gestion), pour savoir qui a créé un rendez-vous.
  // Un compte client n'y a pas toujours accès : null dans ce cas.
  Future<Resultat<({Set<int> connus, Set<int> internes})>> annuaire() => appelerApi(() async {
        const statutsGestion = {'admin', 'super-admin', 'viewer', 'assistant', 'support', 'tech'};
        final reponse = await _dio.get<dynamic>('/users', queryParameters: {'is_active': true, 'per_page': 1000, 'page': 1});
        final corps = reponse.data;
        final pagination = corps is Map ? corps['data'] : null;
        final liste = pagination is Map ? pagination['data'] : pagination;
        final comptes = liste is List ? liste.whereType<Map>().toList() : const <Map>[];
        int? id(Map c) => c['id'] is int ? c['id'] as int : int.tryParse('${c['id']}');
        return (
          connus: {for (final c in comptes) ?id(c)},
          internes: {
            for (final c in comptes)
              if (c['audience'] == 'admin' || (c['audience'] == null && statutsGestion.contains(c['status']))) ?id(c),
          },
        );
      });

  // Créneaux réservables entre deux jours (AAAA-MM-JJ, 60 jours au plus), d'un référent si demandé.
  Future<Resultat<List<InstanceCreneau>>> creneaux(DateTime du, DateTime au, {int? idOrganisateur}) => appelerApi(() async {
        String jour(DateTime d) => d.toUtc().toIso8601String().substring(0, 10);
        final reponse = await _dio.get<dynamic>('/appointment-slots/available', queryParameters: {
          'from': jour(du),
          'to': jour(au),
          'organizer_id': ?idOrganisateur,
        });
        final corps = reponse.data;
        final liste = corps is Map ? corps['data'] : corps;
        return liste is List
            ? liste.whereType<Map>().map((c) => InstanceCreneau.depuisJson(Map<String, dynamic>.from(c))).toList()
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
    int? idProjet,
  }) =>
      appelerApi(() async {
        final reponse = await _dio.post<dynamic>('/appointments', data: {
          'title': titre.trim(),
          'description': description.trim().isEmpty ? null : description.trim(),
          'kind': 'client',
          'organizer_id': ?creneau.idOrganisateur,
          'start_at': creneau.debut.toUtc().toIso8601String(),
          'end_at': creneau.fin.toUtc().toIso8601String(),
          'location_type': enLigne ? 'online' : 'physical',
          'physical_address': enLigne ? null : adresse.trim(),
          'online_provider': enLigne ? 'livekit' : null,
          'appointment_slot_id': creneau.idCreneau,
          'invitees': <Object>[],
          'reminder_offsets': rappels,
          'project_id': ?idProjet,
        });
        return RendezVous.depuisJson(_objet(reponse.data));
      });

  // Décliner exige une raison.
  Future<Resultat<void>> repondre(int id, int idInvite, {required bool accepte, String? motif}) => appelerApi(() async {
        await _dio.post<dynamic>('/appointments/$id/invitees/$idInvite/respond', data: {
          'response_status': accepte ? 'accepted' : 'declined',
          if (!accepte && motif != null && motif.trim().isNotEmpty) 'decline_reason': motif.trim(),
        });
      });

  Future<Resultat<void>> annuler(int id, {String? motif}) => appelerApi(() async {
        await _dio.post<dynamic>('/appointments/$id/cancel', data: {
          'cancellation_reason': motif != null && motif.trim().isNotEmpty ? motif.trim() : null,
        });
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

  static Map<String, dynamic> _objet(Object? corps) {
    final donnees = corps is Map && corps['data'] is Map ? corps['data'] : corps;
    return donnees is Map ? Map<String, dynamic>.from(donnees) : const {};
  }
}

final depotRendezVousProvider = Provider<DepotRendezVous>((ref) => DepotRendezVous(ref.read(dioProvider)));

final rendezVousProvider = FutureProvider<List<RendezVous>>((ref) async {
  return (await ref.read(depotRendezVousProvider).rendezVous()).deballer();
});

final rendezVousProjetProvider = FutureProvider.family<List<RendezVous>, int>((ref, idProjet) async {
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
        (idProjet == null ? null : await chercher(ref.read(rendezVousProjetProvider(idProjet).future)));
  }

  return (await ref.read(depotRendezVousProvider).detail(id, invitesConnus: invitesConnus)).deballer();
});

// Un échec (compte sans accès à l'annuaire) laisse les règles se replier sur le créateur.
final annuaireRendezVousProvider = FutureProvider<({Set<int> connus, Set<int> internes})>((ref) async {
  final resultat = await ref.read(depotRendezVousProvider).annuaire();
  return switch (resultat) {
    Succes(:final donnee) => donnee,
    Echec() => (connus: <int>{}, internes: <int>{}),
  };
});
