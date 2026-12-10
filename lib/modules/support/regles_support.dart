import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../noyau/format/format_cnx.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur.dart';
import 'modeles_support.dart';

// Règles des requêtes, reprises du site web (hooks/use-droits-requetes.ts,
// utilitaires/requetes.ts, utilitaires/prise-en-charge.ts, utilitaires/statuts.ts).

// Droits du compte sur les requêtes, un privilège client.support.* par écran et par action.
class DroitsSupport {
  const DroitsSupport({
    required this.estMembreEntreprise,
    required this.voitSoumises,
    required this.voitCollegues,
    required this.voitRecues,
    required this.voitCnxOne,
    required this.creer,
    required this.joindreCreation,
    required this.ouvrirDetail,
    required this.telecharger,
    required this.annuler,
    required this.noter,
    required this.voirMessagerie,
    required this.ecrire,
    required this.joindreMessage,
    required this.moderer,
    required this.traiter,
  });

  factory DroitsSupport.de(Utilisateur utilisateur) {
    final peut = utilisateur.peut;
    final estMembreEntreprise = utilisateur.estMembreEntreprise;
    return DroitsSupport(
      estMembreEntreprise: estMembreEntreprise,
      voitSoumises: peut('client.support.submitted'),
      voitCollegues: estMembreEntreprise && peut('client.support.submitted.enterprise'),
      voitRecues: peut('client.support.received'),
      voitCnxOne: peut('client.support.cnxone'),
      creer: peut('client.support.create'),
      joindreCreation: peut('client.support.create.attach'),
      ouvrirDetail: peut('client.support.detail'),
      telecharger: peut('client.support.detail.download'),
      annuler: peut('client.support.detail.cancel'),
      noter: peut('client.support.detail.rate'),
      voirMessagerie: peut('client.support.messages'),
      ecrire: peut('client.support.messages.send'),
      joindreMessage: peut('client.support.messages.attach'),
      moderer: peut('client.support.received.moderate'),
      traiter: peut('client.support.received.treat'),
    );
  }

  final bool estMembreEntreprise;
  final bool voitSoumises;
  final bool voitCollegues;
  final bool voitRecues;
  final bool voitCnxOne;
  final bool creer;
  final bool joindreCreation;
  final bool ouvrirDetail;
  final bool telecharger;
  final bool annuler;
  final bool noter;
  final bool voirMessagerie;
  final bool ecrire;
  final bool joindreMessage;
  final bool moderer;
  final bool traiter;
}

// ----- Statuts et priorités -----

// Statuts dans l'ordre du cycle, proposés dans le filtre même sans requête.
const ordreStatuts = ['pending', 'approved', 'treated', 'rejected', 'cancelled'];

const _libellesStatut = {
  'pending': 'En attente',
  'approved': 'Approuvé',
  'cancelled': 'Annulé',
  'rejected': 'Rejeté',
  'treated': 'Traité',
  'reopened': 'Rouverte',
};

String libelleStatut(String statut) => _libellesStatut[statut.toLowerCase()] ?? statut;

// Couleurs du badge de statut (fond, texte), comme le site web.
(Color, Color) couleursStatut(String statut) => switch (statut.toLowerCase()) {
  'pending' => (const Color(0xFFFDF3EA), const Color(0xFFB4531F)),
  'approved' => (const Color(0xFFF2F8F5), const Color(0xFF077A44)),
  'rejected' => (const Color(0xFFFDECEC), const Color(0xFFB53434)),
  'cancelled' => (const Color(0xFFF4F6F5), const Color(0xFF6B7280)),
  'treated' => (const Color(0xFFE6F4F2), const Color(0xFF0F766E)),
  _ => (const Color(0xFFEEF2FF), const Color(0xFF3B4BB8)),
};

// Identifiant de la requête créée, dans `data.id` ou `id` (réponse de POST /requests).
int? idRequeteCreee(Object? reponse) {
  if (reponse is! Map) return null;
  final donnees = reponse['data'];
  final id = donnees is Map ? donnees['id'] : reponse['id'];
  return id is int ? id : int.tryParse('${id ?? ''}');
}

// Couleurs d'une priorité : les libellés usuels ont la leur, les autres un style neutre.
(Color, Color) couleursPriorite(String? priorite) =>
    switch ((priorite ?? '').trim().toLowerCase()) {
      'urgente' => (const Color(0xFFFDECEC), const Color(0xFFB53434)),
      'haute' => (const Color(0xFFFDF3EA), const Color(0xFFB4531F)),
      'faible' => (const Color(0xFFF4F6F5), const Color(0xFF6B7280)),
      _ => (const Color(0xFFF4F6F5), const Color(0xFF354155)),
    };

String _sansAccents(String texte) => texte
    .toLowerCase()
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll(RegExp('[îï]'), 'i')
    .replaceAll(RegExp('[ôö]'), 'o')
    .replaceAll(RegExp('[ùûü]'), 'u')
    .replaceAll('ç', 'c')
    .trim();

// « Planifiée / Non urgente » n'est plus proposée.
bool estPrioriteRetiree(String code) => _sansAccents(code) == 'planifiee / non urgente';

// ----- Catalogue -----

// Domaines de capacités, plateformes digitales, puis catégories créées ; chaque type
// à son rang. « Parler à un expert » a son propre parcours : ce n'est pas un type.
List<CategorieSupport> ordonnerCatalogue(List<CategorieSupport> categories) {
  const ordre = {'capability_domain': 0, 'cnx_platform': 1, 'custom': 2};
  final triees = [
    for (final categorie in categories)
      categorie.avecTypes(
        [
          for (final (index, type) in categorie.types.indexed)
            if (_sansAccents(type.libelle) != 'parler a un expert') (index, type),
        ].trierPar((paire) => paire.$2.ordre ?? paire.$1).map((paire) => paire.$2).toList(),
      ),
  ];
  return triees.trierPar((c) => ordre[c.source] ?? 3);
}

// Type « Projet » (code PROJET_TACHE ou PROJET) : le seul qui demande le projet concerné.
bool estTypeProjet(TypeSupport? type) {
  if (type == null) return false;
  final code = type.code.toUpperCase();
  final libelle = _sansAccents(type.libelle).replaceAll(RegExp(r'\s+'), '');
  return code == 'PROJET_TACHE' ||
      code == 'PROJET' ||
      libelle == 'projet' ||
      libelle == 'projet/tache';
}

// ----- Classement dans les onglets -----

enum OngletRequetes {
  soumises('Soumises'),
  recues('Reçues'),
  attente('En attente'),
  cnxone('CNXONE');

  const OngletRequetes(this.libelle);

  final String libelle;
}

bool estDeMoi(RequeteSupport requete, Utilisateur moi) {
  if (requete.auteur.id != null) return requete.auteur.id == moi.id;
  return requete.auteur.email != null && requete.auteur.email == moi.email;
}

// Reçue par le compte : destinataire ou agent en charge, jamais « toute requête dont
// il n'est pas l'auteur ». Sans liste de destinataires (ancienne réponse) : siInconnu.
bool estAdresseeA(RequeteSupport requete, int idUtilisateur, {required bool siInconnu}) {
  final destinataires = requete.destinataires;
  if (destinataires == null) return siInconnu;
  return destinataires.any((d) => d.id == idUtilisateur) || requete.agent?.id == idUtilisateur;
}

// « En attente » côté client : en attente, reçue par le compte, hors les siennes et hors CNXONE.
bool estEnAttentePourClient(
  RequeteSupport requete,
  Utilisateur moi, {
  required bool estMembreEntreprise,
}) =>
    requete.statut == 'pending' &&
    !requete.estCnxOne &&
    requete.auteur.id != moi.id &&
    estAdresseeA(requete, moi.id, siInconnu: !estMembreEntreprise);

// Requêtes de chaque onglet. Soumises : les siennes et, avec le privilège, celles des
// collègues de l'entreprise (en consultation). Reçues : celles qui lui sont adressées.
Map<OngletRequetes, List<RequeteSupport>> classerRequetes(
  List<RequeteSupport> requetes,
  Utilisateur moi,
  DroitsSupport droits,
) {
  bool pourMoi(RequeteSupport r) => estAdresseeA(r, moi.id, siInconnu: !droits.estMembreEntreprise);
  final natives = requetes.where((r) => !r.estCnxOne);
  return {
    if (droits.voitSoumises)
      OngletRequetes.soumises: natives
          .where((r) => estDeMoi(r, moi) || (droits.voitCollegues && !pourMoi(r)))
          .toList(),
    if (droits.voitRecues) ...{
      OngletRequetes.recues: natives.where((r) => !estDeMoi(r, moi) && pourMoi(r)).toList(),
      OngletRequetes.attente: requetes
          .where(
            (r) => estEnAttentePourClient(r, moi, estMembreEntreprise: droits.estMembreEntreprise),
          )
          .toList(),
    },
    if (droits.voitCnxOne) OngletRequetes.cnxone: requetes.where((r) => r.estCnxOne).toList(),
  };
}

// Sens d'une requête ouverte, d'après elle-même : la sienne ou un ticket CNXONE est
// « envoyée », celle qui lui est adressée « reçue », celle d'un collègue « envoyée ».
bool estRecue(RequeteSupport requete, Utilisateur moi, {required bool estMembreEntreprise}) {
  if (estDeMoi(requete, moi) || requete.estCnxOne) return false;
  return estAdresseeA(requete, moi.id, siInconnu: !estMembreEntreprise);
}

// Recherche (objet, numéro, description) et statut.
List<RequeteSupport> filtrerRequetes(
  List<RequeteSupport> requetes, {
  String recherche = '',
  String? statut,
}) {
  final texte = recherche.trim().toLowerCase();
  return requetes
      .where((r) => statut == null || r.statut == statut)
      .where(
        (r) =>
            texte.isEmpty ||
            [r.sujet, r.numero, r.description].any((champ) => champ.toLowerCase().contains(texte)),
      )
      .toList();
}

// ----- Messagerie -----

// Sous-titre dans la messagerie : « Ouverte il y a 2 jours » ou « Clôturée le 12/11/2026 ».
// Actions possibles sur une requête pour le compte connecté, comme le site web
// (menu « ⋮ » de la messagerie et boutons du détail).
class ActionsRequete {
  const ActionsRequete({
    required this.moderer,
    required this.traiter,
    required this.annuler,
    required this.rouvrir,
  });

  // Approuver ou rejeter une requête reçue en attente.
  final bool moderer;

  // Marquer comme traitée une requête approuvée qu'on a en charge.
  final bool traiter;

  // Annuler sa propre requête, dans les six heures.
  final bool annuler;

  // Rouvrir sa requête traitée quand la réponse ne suffit pas.
  final bool rouvrir;

  bool get aucune => !moderer && !traiter && !annuler && !rouvrir;
}

ActionsRequete actionsRequete(RequeteSupport requete, Utilisateur moi) {
  final droits = DroitsSupport.de(moi);
  final recue = estRecue(requete, moi, estMembreEntreprise: droits.estMembreEntreprise);
  final mienne = requete.auteur.id != null && requete.auteur.id == moi.id;
  final charge = priseEnCharge(requete, moi.id);
  final agent = requete.cycle?.agent ?? requete.agent;
  return ActionsRequete(
    // Pris en charge par quelqu'un d'autre : approuver ou rejeter lui revient.
    moderer:
        recue &&
        requete.statut == 'pending' &&
        droits.moderer &&
        !(agent != null && agent.id != moi.id),
    traiter:
        recue &&
        requete.statut == 'approved' &&
        droits.traiter &&
        (charge.etat == PriseEnCharge.moi || charge.etat == PriseEnCharge.inconnu),
    annuler: !recue && mienne && droits.annuler && peutEtreAnnulee(requete),
    rouvrir: !recue && mienne && requete.statut == 'treated',
  );
}

// Messagerie (comme le site web) : la personne affichée sur la ligne. Pour une requête
// reçue, le demandeur ; pour la sienne, l'agent, sinon les destinataires (une fois chacun).
String interlocuteurRequete(RequeteSupport requete, Utilisateur moi) {
  if (!estDeMoi(requete, moi)) {
    return requete.auteur.nom.isEmpty ? 'Demandeur' : requete.auteur.nom;
  }
  final agent = requete.agent?.nom ?? '';
  if (agent.isNotEmpty) return agent;
  final noms = {
    for (final personne in requete.destinataires ?? const <PersonneRequete>[])
      if (personne.nom.isNotEmpty) personne.nom,
  };
  if (noms.isNotEmpty) return noms.join(', ');
  return requete.estCnxOne ? 'Support CNX ONE' : 'Destinataires';
}

// Nom d'équipe affiché côté client à la place des membres CNX (« Équipe CNX4-0 »).
bool estNomEquipe(String? nom) =>
    nom != null && RegExp(r'^équipe\b', caseSensitive: false).hasMatch(nom.trim());

// Vraie photo d'un compte : le fichier déposé, sinon l'adresse, sauf les avatars
// générés (ui-avatars, gravatar) qui ne valent pas mieux que les initiales.
String? vraiePhoto({String? chemin, String? adresse}) {
  if (chemin != null && chemin.trim().isNotEmpty) return chemin.trim();
  if (adresse == null || adresse.trim().isEmpty) return null;
  final generee = RegExp(r'ui-avatars\.com|gravatar\.com/avatar', caseSensitive: false);
  return generee.hasMatch(adresse) ? null : adresse.trim();
}

// Compte dont la photo s'affiche sur la ligne, comme le site web : le demandeur pour
// une requête reçue ; pour la sienne, l'agent, sinon le destinataire unique.
// Jamais la fiche d'une équipe masquée, pour ne pas révéler qui se cache derrière.
int? idPhotoInterlocuteur(RequeteSupport requete, Utilisateur moi) {
  if (estNomEquipe(interlocuteurRequete(requete, moi))) return null;
  if (!estDeMoi(requete, moi)) return requete.auteur.id;
  final agent = requete.agent?.id;
  if (agent != null) return agent;
  final destinataires = requete.destinataires ?? const <PersonneRequete>[];
  return destinataires.length == 1 ? destinataires.single.id : null;
}

// Date d'une ligne de la messagerie, comme WhatsApp et le site web :
// l'heure aujourd'hui, « Hier », le jour de la semaine, puis la date.
String dateListeRequete(DateTime? date, {DateTime? maintenant}) {
  if (date == null) return '';
  final local = date.toLocal();
  final ici = maintenant ?? DateTime.now();
  final ecart = DateTime(
    ici.year,
    ici.month,
    ici.day,
  ).difference(DateTime(local.year, local.month, local.day)).inDays;
  if (ecart <= 0) return FormatCnx.heure(local);
  if (ecart == 1) return 'Hier';
  if (ecart < 7) return DateFormat('EEEE', 'fr_FR').format(local);
  return FormatCnx.date(local);
}

String sousTitreRequete(RequeteSupport requete, {DateTime? maintenant}) {
  final date = requete.majLe ?? requete.creeLe;
  if (date == null) return '';
  if (estCloturee(requete.statut)) return 'Clôturée le ${FormatCnx.date(date)}';
  final ouverture = requete.creeLe ?? date;
  if ((maintenant ?? DateTime.now()).difference(ouverture).inDays >= 7) {
    return 'Ouverte le ${FormatCnx.date(ouverture)}';
  }
  return 'Ouverte ${FormatCnx.depuis(ouverture, maintenant: maintenant)}';
}

// La requête ouvre sa conversation, au nom de son auteur : sa description avec la
// première pièce jointe, puis les pièces jointes suivantes, chacune dans sa bulle.
List<CommentaireRequete> messagesInitiaux(RequeteSupport requete) {
  final pieces = requete.piecesJointes;
  if (requete.description.isEmpty && pieces.isEmpty) return const [];
  CommentaireRequete message(String texte, PieceJointeRequete? piece) => CommentaireRequete(
    id: 0,
    texte: texte,
    nomAuteur: requete.auteur.nom.isEmpty ? 'Demandeur' : requete.auteur.nom,
    idAuteur: requete.auteur.id,
    date: requete.creeLe,
    pieceJointe: piece,
  );
  return [
    message(requete.description, pieces.firstOrNull),
    for (final piece in pieces.skip(1)) message('', piece),
  ];
}

// ----- Détail -----

// Une requête en attente s'annule par son auteur dans les six heures.
bool peutEtreAnnulee(RequeteSupport requete, {DateTime? maintenant}) {
  final creeLe = requete.creeLe;
  if (requete.statut != 'pending' || creeLe == null) return false;
  return (maintenant ?? DateTime.now()).difference(creeLe) <= const Duration(hours: 6);
}

// Traitée, rejetée ou annulée : lecture seule.
bool estCloturee(String statut) => const {'treated', 'rejected', 'cancelled'}.contains(statut);

// Motif d'un rejet : l'API ne l'expose pas, il est dans le dernier commentaire qui parle de rejet ou de motif.
String? motifRejet(String statut, List<CommentaireRequete> commentaires) {
  if (statut != 'rejected') return null;
  return commentaires.reversed
      .where((c) => RegExp('rejet|motif', caseSensitive: false).hasMatch(c.texte))
      .firstOrNull
      ?.texte;
}

// Qui a la requête en charge : moi, un autre (avec son nom s'il n'est pas masqué),
// personne, ou inconnu (le serveur tranche à la clôture).
enum PriseEnCharge { personne, moi, autre, inconnu }

bool _nomMasque(String nom) =>
    nom.trim().isEmpty || RegExp(r'^équipe\b', caseSensitive: false).hasMatch(nom.trim());

({PriseEnCharge etat, String? nom}) priseEnCharge(RequeteSupport requete, int idUtilisateur) {
  final agent = requete.cycle?.agent ?? requete.agent;
  if (agent == null) return (etat: PriseEnCharge.personne, nom: null);
  final nomReel = _nomMasque(agent.nom) ? null : agent.nom.trim();
  if (requete.assigneeAMoi != null) {
    return requete.assigneeAMoi!
        ? (etat: PriseEnCharge.moi, nom: null)
        : (etat: PriseEnCharge.autre, nom: nomReel);
  }
  if (nomReel != null) {
    return agent.id == idUtilisateur
        ? (etat: PriseEnCharge.moi, nom: null)
        : (etat: PriseEnCharge.autre, nom: nomReel);
  }
  final destinataires = requete.destinataires ?? const [];
  if (destinataires.length == 1 && destinataires.first.id == idUtilisateur) {
    return (etat: PriseEnCharge.moi, nom: null);
  }
  final nomme = destinataires.where((d) => d.id != null && d.id == agent.id).firstOrNull;
  if (nomme != null) {
    return nomme.id == idUtilisateur
        ? (etat: PriseEnCharge.moi, nom: null)
        : (etat: PriseEnCharge.autre, nom: nomme.nom);
  }
  return (etat: PriseEnCharge.inconnu, nom: null);
}

class EtapeSuivi {
  const EtapeSuivi({
    required this.libelle,
    required this.faite,
    required this.annulee,
    this.precision,
  });

  final String libelle;
  final bool faite;
  final bool annulee;

  // Date ou nom de l'agent sous l'étape.
  final String? precision;
}

// Étapes du suivi. Le cycle est l'état courant, pas un historique : une requête
// traitée a forcément été approuvée. Rejetée, toutes ses étapes sont marquées ;
// annulée, aucune.
List<EtapeSuivi> etapesSuivi(RequeteSupport requete, {required bool recue}) {
  final annulee = requete.statut == 'cancelled';
  final rejetee = requete.statut == 'rejected';
  final cycle = requete.cycle;
  String dateHeure(DateTime d) => '${FormatCnx.date(d)} ${FormatCnx.heure(d)}';
  EtapeSuivi etape(String libelle, bool atteinte, [String? precision]) => EtapeSuivi(
    libelle: libelle,
    faite: !annulee && (rejetee || atteinte),
    annulee: annulee,
    precision: precision,
  );

  final agent = cycle?.agent;
  return [
    etape(
      'Ouverture de la requête',
      cycle?.estOuverte ?? false,
      requete.creeLe == null ? null : dateHeure(requete.creeLe!),
    ),
    etape(
      recue ? 'Agent assigné' : 'Prise en charge',
      agent != null || cycle?.statut == 'treated',
      agent != null && !_nomMasque(agent.nom) ? agent.nom : null,
    ),
    etape('Approuvée', cycle?.statut == 'approved' || cycle?.statut == 'treated'),
    etape(
      'Traitée',
      cycle?.statut == 'treated',
      cycle?.traiteeLe == null ? null : dateHeure(cycle!.traiteeLe!),
    ),
  ];
}

extension _TriPar<T> on Iterable<T> {
  // Tri stable par une clé entière.
  List<T> trierPar(int Function(T element) cle) {
    final paires = indexed.toList()
      ..sort((a, b) {
        final ecart = cle(a.$2).compareTo(cle(b.$2));
        return ecart != 0 ? ecart : a.$1.compareTo(b.$1);
      });
    return [for (final (_, element) in paires) element];
  }
}

// Texte compacté pour comparer des noms : sans accents, espaces ni ponctuation.
String _compacter(String? texte) => _sansAccents(texte ?? '').replaceAll(RegExp('[^a-z0-9]'), '');

// Type imposé par la cible d'une demande venue de Mes demandes, comme le site web :
// le type rattaché à la plateforme ou au domaine, sinon celui de même code ou de même nom
// dans une catégorie de la bonne source.
({CategorieSupport categorie, TypeSupport type})? typeDeLaCible(
  List<CategorieSupport> categories,
  CibleRequete? cible,
) {
  if (cible == null) return null;
  final source = cible.idPlateforme != null
      ? 'cnx_platform'
      : cible.idDomaine != null
      ? 'capability_domain'
      : null;
  if (source == null) return null;
  final paires = [
    for (final categorie in categories)
      for (final type in categorie.types)
        if (type.actif) (categorie: categorie, type: type),
  ];
  return paires
          .where(
            (p) =>
                (cible.idPlateforme != null && p.type.idPlateforme == cible.idPlateforme) ||
                (cible.idDomaine != null && p.type.idDomaine == cible.idDomaine),
          )
          .firstOrNull ??
      paires
          .where(
            (p) =>
                p.categorie.source == source &&
                ((cible.code != null &&
                        cible.code!.isNotEmpty &&
                        _compacter(p.type.code) == _compacter(cible.code)) ||
                    (cible.nom != null &&
                        cible.nom!.isNotEmpty &&
                        _compacter(p.type.libelle) == _compacter(cible.nom))),
          )
          .firstOrNull;
}

// Type pré-rempli par son libellé (« Technique »), sans cible.
({CategorieSupport categorie, TypeSupport type})? typeDeLibelle(
  List<CategorieSupport> categories,
  String? libelle,
) {
  if (libelle == null || libelle.isEmpty) return null;
  for (final categorie in categories) {
    for (final type in categorie.types) {
      if (type.actif && _compacter(type.libelle) == _compacter(libelle)) {
        return (categorie: categorie, type: type);
      }
    }
  }
  return null;
}
