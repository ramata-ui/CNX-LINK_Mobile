import 'package:flutter/material.dart';

import '../../noyau/format/format_cnx.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur.dart';
import 'modeles_rendez_vous.dart';

// Règles des rendez-vous, reprises du site web (utilitaires/regles.ts, libelles.ts,
// dates.ts, salle.ts, invites.ts et tiroir-rendez-vous.client.tsx).

// Droits du compte, un privilège client.appointments.* par action.
class DroitsRendezVous {
  const DroitsRendezVous({
    required this.demander,
    required this.ouvrirDetail,
    required this.repondre,
    required this.rejoindre,
    required this.gerer,
  });

  factory DroitsRendezVous.de(Utilisateur utilisateur) {
    final peut = utilisateur.peut;
    return DroitsRendezVous(
      demander: peut('client.appointments.request'),
      ouvrirDetail: peut('client.appointments.detail'),
      repondre: peut('client.appointments.detail.respond'),
      rejoindre: peut('client.appointments.detail.join'),
      gerer: peut('client.appointments.detail.manage'),
    );
  }

  final bool demander;
  final bool ouvrirDetail;
  final bool repondre;
  final bool rejoindre;

  // Annuler ou terminer un rendez-vous qu'il organise ou a créé.
  final bool gerer;
}

// ----- Libellés -----

const _libellesStatut = {
  'pending': 'En attente',
  'confirmed': 'Confirmé',
  'cancelled': 'Annulé',
  'completed': 'Terminé',
};

String libelleStatutRendezVous(String statut) => _libellesStatut[statut] ?? statut;

(Color, Color) couleursStatutRendezVous(String statut) => switch (statut) {
  'confirmed' => (const Color(0xFFF2F8F5), const Color(0xFF077A44)),
  'pending' => (const Color(0xFFFDF3EA), const Color(0xFFB4531F)),
  'cancelled' => (const Color(0xFFFDECEC), const Color(0xFFB53434)),
  _ => (const Color(0xFFF4F6F5), const Color(0xFF6B7280)),
};

const libellesReponse = {
  'pending': 'Pas encore répondu',
  'accepted': 'Participe',
  'declined': 'Ne participera pas',
};

// Lieu en clair ; avecAdresse donne l'adresse d'un rendez-vous en présentiel.
String libelleLieu(RendezVous rendezVous, {bool avecAdresse = false}) {
  if (!rendezVous.enLigne) {
    return avecAdresse ? (rendezVous.adressePhysique ?? 'Présentiel') : 'Présentiel';
  }
  if (rendezVous.outilVisio == 'google_meet') return 'Google Meet';
  return avecAdresse ? 'Visioconférence CNX-LINK' : 'Visio CNX-LINK';
}

// ----- Période -----

enum PeriodeRendezVous {
  aVenir('À venir'),
  aujourdhui("Aujourd'hui"),
  passes('Passés'),
  tout('Toutes les dates');

  const PeriodeRendezVous(this.libelle);

  final String libelle;
}

// « À venir » garde les rendez-vous en cours, pour pouvoir les rejoindre.
bool correspondALaPeriode(
  RendezVous rendezVous,
  PeriodeRendezVous periode, {
  DateTime? maintenant,
}) {
  final present = maintenant ?? DateTime.now();
  return switch (periode) {
    PeriodeRendezVous.tout => true,
    PeriodeRendezVous.aujourdhui => DateUtils.isSameDay(rendezVous.debut, present),
    PeriodeRendezVous.aVenir => !rendezVous.fin.isBefore(present),
    PeriodeRendezVous.passes => rendezVous.fin.isBefore(present),
  };
}

// ----- Visibilité et invitations -----

// Le compte organise, a créé ou est invité au rendez-vous.
bool estVisiblePour(RendezVous rendezVous, int idUtilisateur) =>
    rendezVous.idOrganisateur == idUtilisateur ||
    rendezVous.idCreateur == idUtilisateur ||
    rendezVous.invites.any((i) => i.idUtilisateur == idUtilisateur);

// Mon invitation, par compte ou par e-mail (invité par e-mail avant d'avoir son compte).
InviteRendezVous? monInvitation(RendezVous rendezVous, Utilisateur moi) {
  final email = moi.email.toLowerCase();
  return rendezVous.invites.where((i) => i.idUtilisateur == moi.id).firstOrNull ??
      rendezVous.invites
          .where(
            (i) =>
                i.idUtilisateur == null &&
                email.isNotEmpty &&
                (i.email ?? '').toLowerCase() == email,
          )
          .firstOrNull;
}

// Où en est un rendez-vous externe : demande du client à approuver, date proposée
// en attente de sa réponse, refus… `idsInternes` : comptes du cabinet connus ; un
// créateur inconnu est une demande client seulement s'il s'agit de soi.
class EtatDemande {
  const EtatDemande({
    required this.estDemandeClient,
    required this.estDateFixee,
    required this.estDemandeEnAttente,
    required this.estEnAttenteClient,
    required this.estDateRefusee,
    required this.estReponseRouverte,
  });

  factory EtatDemande.de(
    RendezVous rendezVous,
    int idUtilisateur, {
    Set<int> idsInternes = const {},
    Set<int> idsConnus = const {},
  }) {
    final createur = rendezVous.idCreateur;
    final estDemandeClient =
        rendezVous.type == 'client' &&
        (createur != null && idsConnus.contains(createur)
            ? !idsInternes.contains(createur)
            : createur == idUtilisateur);
    final enAttente = rendezVous.statut == 'pending' && rendezVous.type == 'client';
    final estDateFixee = estDemandeClient && rendezVous.approuveLe != null;
    final estDemandeEnAttente = enAttente && estDemandeClient && !estDateFixee;
    final estEnAttenteClient = enAttente && (!estDemandeClient || estDateFixee);
    final principalRefuse = rendezVous.invitePrincipal?.reponse == 'declined';
    return EtatDemande(
      estDemandeClient: estDemandeClient,
      estDateFixee: estDateFixee,
      estDemandeEnAttente: estDemandeEnAttente,
      estEnAttenteClient: estEnAttenteClient,
      estDateRefusee: estDemandeEnAttente && principalRefuse,
      estReponseRouverte: estEnAttenteClient && estDateFixee && principalRefuse,
    );
  }

  final bool estDemandeClient;
  final bool estDateFixee;
  final bool estDemandeEnAttente;
  final bool estEnAttenteClient;
  final bool estDateRefusee;
  final bool estReponseRouverte;
}

// ----- Visio -----

// Tolérance d'horloge : la salle s'ouvre jusqu'à une minute avant l'heure.
bool estReunionCommencee(DateTime debut, {DateTime? maintenant}) =>
    !debut.subtract(const Duration(minutes: 1)).isAfter(maintenant ?? DateTime.now());

// Joignable : en ligne, confirmé, de l'heure de début à la fin.
bool estJoignable(RendezVous rendezVous, {DateTime? maintenant}) {
  final present = maintenant ?? DateTime.now();
  if (rendezVous.statut != 'confirmed' || !rendezVous.enLigne) return false;
  if (rendezVous.outilVisio == 'google_meet' && rendezVous.lienGoogleMeet == null) return false;
  return estReunionCommencee(rendezVous.debut, maintenant: present) &&
      present.isBefore(rendezVous.fin);
}

// « à 14h30 » aujourd'hui, sinon « le 21/10 à 14h30 ».
String libelleOuverture(DateTime debut, {DateTime? maintenant}) {
  final heure =
      '${debut.hour.toString().padLeft(2, '0')}h${debut.minute.toString().padLeft(2, '0')}';
  if (DateUtils.isSameDay(debut, maintenant ?? DateTime.now())) return 'à $heure';
  return 'le ${debut.day.toString().padLeft(2, '0')}/${debut.month.toString().padLeft(2, '0')} à $heure';
}

// ----- Prise de rendez-vous -----

// Rappels cochés par défaut, en minutes avant le rendez-vous, et raccourcis proposés.
const rappelsParDefaut = [1440, 60];
const rappelsRapides = [1440, 60, 15];

// Rappels proposés seulement pour un rendez-vous à 24 h ou plus.
bool sontRappelsPermis(DateTime? debut, {DateTime? maintenant}) =>
    debut != null && debut.difference(maintenant ?? DateTime.now()) >= const Duration(hours: 24);

String libelleRappel(int minutes) {
  if (minutes >= 1440 && minutes % 1440 == 0) {
    return '${minutes ~/ 1440} jour${minutes >= 2880 ? 's' : ''} avant';
  }
  if (minutes >= 60 && minutes % 60 == 0) {
    return '${minutes ~/ 60} heure${minutes >= 120 ? 's' : ''} avant';
  }
  return '$minutes min avant';
}

// Créneaux réservables, regroupés par jour : ni complets, ni commencés, ni à un
// horaire où le compte a déjà un rendez-vous (la capacité ne le détecte pas).
Map<DateTime, List<InstanceCreneau>> creneauxParJour(
  List<InstanceCreneau> instances, {
  Set<DateTime> debutsExclus = const {},
  DateTime? maintenant,
}) {
  final present = maintenant ?? DateTime.now();
  final jours = <DateTime, List<InstanceCreneau>>{};
  final triees =
      instances
          .where((i) => i.disponible && i.debut.isAfter(present) && !debutsExclus.contains(i.debut))
          .toList()
        ..sort((a, b) => a.debut.compareTo(b.debut));
  for (final instance in triees) {
    jours.putIfAbsent(DateUtils.dateOnly(instance.debut), () => []).add(instance);
  }
  return jours;
}

// Débuts déjà réservés par le compte (rendez-vous en attente ou confirmés).
Set<DateTime> debutsReserves(List<RendezVous> rendezVous, int idUtilisateur) => {
  for (final r in rendezVous)
    if (estVisiblePour(r, idUtilisateur) && (r.statut == 'pending' || r.statut == 'confirmed'))
      r.debut,
};

// « mardi 4 novembre, 14h30 – 15h00 ».
String libelleHoraire(RendezVous rendezVous) {
  String heure(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}h${d.minute.toString().padLeft(2, '0')}';
  return '${FormatCnx.jourComplet(rendezVous.debut)}, ${heure(rendezVous.debut)} – ${heure(rendezVous.fin)}';
}

// ----- Historique -----

// Comme le site web : rendez-vous passés, ou terminés avant leur heure de fin.
bool estDansHistorique(RendezVous rendezVous, {DateTime? maintenant}) =>
    rendezVous.statut == 'completed' ||
    correspondALaPeriode(rendezVous, PeriodeRendezVous.passes, maintenant: maintenant);

// Filtre « Statut » du panneau Historique du site web.
enum FiltreHistorique {
  tous('Tous les statuts'),
  termines('Terminés'),
  annules('Annulés'),
  nonClotures('Passés non clôturés');

  const FiltreHistorique(this.libelle);

  final String libelle;
}

bool correspondAuFiltreHistorique(RendezVous rendezVous, FiltreHistorique filtre) =>
    switch (filtre) {
      FiltreHistorique.tous => true,
      FiltreHistorique.termines => rendezVous.statut == 'completed',
      FiltreHistorique.annules => rendezVous.statut == 'cancelled',
      FiltreHistorique.nonClotures =>
        rendezVous.statut != 'completed' && rendezVous.statut != 'cancelled',
    };

// Membres d'un rendez-vous : organisateur puis invités, sans doublon.
List<String> membresRendezVous(RendezVous rendezVous) => {
  ?rendezVous.nomOrganisateur,
  for (final invite in rendezVous.invites) invite.nomAffiche,
}.toList();

// Recherche du site web : objet, projet ou membre, sans tenir compte des accents.
bool correspondALaRechercheHistorique(RendezVous rendezVous, String recherche) {
  final terme = _sansAccents(recherche.trim());
  if (terme.isEmpty) return true;
  return [
    rendezVous.titre,
    rendezVous.nomProjet ?? '',
    ...membresRendezVous(rendezVous),
  ].any((valeur) => _sansAccents(valeur).contains(terme));
}

String _sansAccents(String texte) => texte
    .toLowerCase()
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll(RegExp('[îï]'), 'i')
    .replaceAll(RegExp('[ôö]'), 'o')
    .replaceAll(RegExp('[ùûü]'), 'u')
    .replaceAll('ç', 'c');

// ----- Google Meet -----

// Comme le site web : Google Meet impossible si l'organisateur du créneau (ou,
// sans organisateur connu, tous) n'a pas connecté son Google Agenda. Sans la
// liste des organisateurs, rien n'est bloqué.
bool estMeetIndisponible({
  required bool enLigne,
  required String outilVisio,
  required int? idOrganisateur,
  required Map<int, bool>? agendas,
}) {
  if (!enLigne || outilVisio != 'google_meet' || agendas == null) return false;
  final agenda = idOrganisateur == null ? null : agendas[idOrganisateur];
  if (agenda != null) return !agenda;
  return agendas.isNotEmpty && agendas.values.every((connecte) => !connecte);
}
