import 'modeles_rendez_vous.dart';

// Règles de la salle de visio, reprises du site web
// (fonctionnalites/rendez-vous/utilitaires/visio.ts).

// Sujets LiveKit partagés avec le site, chacun isolé des autres.
const sujetReactionVisio = 'reaction';
// Nouvelle heure de fin diffusée après une prolongation.
const sujetFinVisio = 'meeting-end';
// Co-animateur désigné ou retiré par l'organisateur.
const sujetAnimationVisio = 'host-delegation';

// Réactions proposées dans la salle.
const reactionsVisio = ['👍', '👏', '❤️', '😂', '🎉'];

// Compte à rebours affiché 2 minutes avant l'heure de fin.
const alerteFinVisio = Duration(minutes: 2);

// Raison de la sortie de la salle, avec le titre de l'écran de fin.
enum FinVisio {
  quittee('Vous avez quitté la réunion'),
  termineePourTous('Vous avez terminé la réunion pour tous les participants'),
  termineeParHote("La réunion a été terminée par l'organisateur"),
  exclu("L'organisateur vous a retiré de la réunion"),
  heureAtteinte("La réunion est terminée : l'heure de fin est atteinte");

  const FinVisio(this.titre);

  final String titre;
}

// « 1:07 » pour le compte à rebours de fin.
String compteAReboursVisio(Duration reste) {
  final secondes = reste.inSeconds.clamp(0, 359999);
  return '${secondes ~/ 60}:${(secondes % 60).toString().padLeft(2, '0')}';
}

bool _memeNom(String? a, String? b) =>
    a != null &&
    b != null &&
    a.trim().isNotEmpty &&
    a.trim().toLowerCase() == b.trim().toLowerCase();

// Compte d'un participant, pour lui déléguer l'animation : l'identité LiveKit
// finit par l'id du compte ou de l'invitation, recoupé par le nom ; null pour
// un invité sans compte.
int? idCompteParticipant({
  required String identite,
  required String nom,
  required AnnuaireRendezVous annuaire,
  required List<InviteRendezVous> invites,
}) {
  final chiffres = RegExp(r'(\d+)\s*$').firstMatch(identite)?.group(1);
  final id = chiffres == null ? null : int.tryParse(chiffres);
  if (id != null && id > 0) {
    final personne = annuaire.personnes[id];
    if (personne != null && (nom.isEmpty || _memeNom(personne.nom, nom))) return id;
    final invite = invites.where((i) => i.id == id).firstOrNull;
    if (invite != null && (nom.isEmpty || _memeNom(invite.nom, nom) || personne == null)) {
      return invite.idUtilisateur;
    }
    if (personne != null) return id;
  }
  final parNom = annuaire.personnes.values.where((p) => _memeNom(p.nom, nom)).firstOrNull;
  if (parNom != null) return parNom.id;
  return invites
      .where((i) => i.idUtilisateur != null && _memeNom(i.nom, nom))
      .firstOrNull
      ?.idUtilisateur;
}

// Droits dans la salle, comme le site : l'organisateur anime ; le co-animateur
// aussi ; inviter pour qui gère les rendez-vous, l'organisateur ou le créateur ;
// enregistrer pour qui gère, a le droit d'enregistrer, ou est du cabinet.
class DroitsSalleVisio {
  const DroitsSalleVisio({
    required this.estOrganisateur,
    required this.peutAnimer,
    required this.peutInviter,
    required this.peutEnregistrer,
  });

  factory DroitsSalleVisio.de({
    required RendezVous rendezVous,
    required int idUtilisateur,
    required int? idCoAnimateur,
    required bool peutGerer,
    required bool aDroitEnregistrer,
    required bool estDuCabinet,
  }) {
    final organisateur = rendezVous.idOrganisateur == idUtilisateur;
    return DroitsSalleVisio(
      estOrganisateur: organisateur,
      peutAnimer: organisateur || idCoAnimateur == idUtilisateur,
      peutInviter: peutGerer || organisateur || rendezVous.idCreateur == idUtilisateur,
      peutEnregistrer: peutGerer || aDroitEnregistrer || estDuCabinet,
    );
  }

  static const aucun = DroitsSalleVisio(
    estOrganisateur: false,
    peutAnimer: false,
    peutInviter: false,
    peutEnregistrer: false,
  );

  final bool estOrganisateur;
  final bool peutAnimer;
  final bool peutInviter;
  final bool peutEnregistrer;
}
