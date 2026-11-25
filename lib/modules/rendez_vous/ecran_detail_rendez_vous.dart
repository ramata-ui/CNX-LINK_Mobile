import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/onglets/bloc_fiche.dart';
import 'carte_rendez_vous.dart';
import 'depot_rendez_vous.dart';
import 'modeles_rendez_vous.dart';
import 'regles_rendez_vous.dart';

// Détail d'un rendez-vous, comme le tiroir du site web. Un rendez-vous externe suit
// deux sens : demandé par le client, il attend que le cabinet fixe la date, puis que
// le client l'accepte ; proposé par le cabinet, il attend la réponse du client
// principal. Décliner exige une raison. L'organisateur ou le créateur peut l'annuler
// tant qu'il n'a pas commencé, puis le terminer ; la visio s'ouvre à l'heure de début.
class EcranDetailRendezVous extends ConsumerWidget {
  const EcranDetailRendezVous({super.key, required this.idRendezVous});

  final int idRendezVous;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rendezVous = ref.watch(detailRendezVousProvider(idRendezVous));
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;

    return Scaffold(
      body: Column(
        children: [
          Entete(titre: rendezVous.value?.titre ?? 'Rendez-vous', avecRetour: true),
          Expanded(
            child: AffichageAsynchrone(
              formeChargement: FormeSquelette.fiche,
              valeur: rendezVous,
              surReessai: () => ref.invalidate(detailRendezVousProvider(idRendezVous)),
              contenu: (rendezVous) => utilisateur == null
                  ? const AffichageChargement(forme: FormeSquelette.fiche)
                  : _Detail(rendezVous: rendezVous, utilisateur: utilisateur),
            ),
          ),
        ],
      ),
    );
  }
}

class _Detail extends ConsumerStatefulWidget {
  const _Detail({required this.rendezVous, required this.utilisateur});

  final RendezVous rendezVous;
  final Utilisateur utilisateur;

  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  Timer? _minuterie;
  bool _actionEnCours = false;

  @override
  void initState() {
    super.initState();
    // Le bouton « Rejoindre » s'active seul à l'heure de début.
    if (!estReunionCommencee(widget.rendezVous.debut)) {
      _minuterie = Timer.periodic(const Duration(seconds: 10), (_) {
        if (estReunionCommencee(widget.rendezVous.debut)) _minuterie?.cancel();
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _minuterie?.cancel();
    super.dispose();
  }

  void _recharger() {
    ref.invalidate(detailRendezVousProvider(widget.rendezVous.id));
    ref.invalidate(rendezVousProvider);
    if (widget.rendezVous.idProjet != null) {
      ref.invalidate(rendezVousProjetProvider(widget.rendezVous.idProjet!));
    }
  }

  Future<void> _executer(
    Future<Resultat<void>> Function(DepotRendezVous depot) appel,
    String succes,
  ) async {
    setState(() => _actionEnCours = true);
    final resultat = await appel(ref.read(depotRendezVousProvider));
    if (!mounted) return;
    setState(() => _actionEnCours = false);
    switch (resultat) {
      case Succes():
        afficherMessage(context, succes);
        _recharger();
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.rendezVous;
    final moi = widget.utilisateur;
    final droits = DroitsRendezVous.de(moi);
    final annuaire = ref.watch(annuaireRendezVousProvider).value;
    final etat = EtatDemande.de(
      r,
      moi.id,
      idsInternes: annuaire?.internes ?? const {},
      idsConnus: annuaire?.connus ?? const {},
    );
    final invitation = monInvitation(r, moi);
    final maintenant = DateTime.now();
    final estAVenir = r.statut == 'pending' || r.statut == 'confirmed';
    final estModifiable = estAVenir && r.debut.isAfter(maintenant);
    final peutAgir = (r.idOrganisateur == moi.id || r.idCreateur == moi.id) && droits.gerer;
    final estOuvert =
        r.statut != 'cancelled' && r.statut != 'completed' && r.fin.isAfter(maintenant);
    // Le créateur ne répond pas à son propre rendez-vous, sauf à la date fixée de sa demande.
    final peutRepondre =
        estOuvert &&
        invitation != null &&
        (r.idCreateur != moi.id || etat.estDateFixee) &&
        droits.repondre;
    final doisConfirmer =
        etat.estEnAttenteClient &&
        peutRepondre &&
        invitation.id == r.idInvitePrincipal &&
        (invitation.reponse == 'pending' || etat.estReponseRouverte);
    final peutTerminer =
        r.statut == 'confirmed' &&
        !r.debut.isAfter(maintenant) &&
        r.idOrganisateur == moi.id &&
        droits.gerer;

    return RefreshIndicator(
      color: CouleursCnx.primaire,
      onRefresh: () => ref.refresh(detailRendezVousProvider(r.id).future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          if (r.adresseCouverture != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                r.adresseCouverture!,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          BlocFiche(
            enfant: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PastilleStatutRendezVous(statut: r.statut),
                const SizedBox(height: 10),
                Text(
                  r.titre,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.25),
                ),
                if (r.description != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    r.description!,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: CouleursCnx.texteCorps,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                _Ligne(icone: Icons.event_rounded, texte: libelleHoraire(r)),
                _Ligne(
                  icone: r.enLigne ? Icons.videocam_outlined : Icons.place_outlined,
                  texte: libelleLieu(r, avecAdresse: true),
                ),
                if (r.idProjet != null)
                  _Ligne(
                    icone: Icons.folder_outlined,
                    texte: r.nomProjet ?? 'Projet #${r.idProjet}',
                    surAppui: moi.peut('client.pipeline')
                        ? () => context.push(Routes.versFicheProjet(r.idProjet!))
                        : null,
                  ),
                if (r.nomCreateur != null)
                  _Ligne(
                    icone: Icons.person_outline_rounded,
                    texte:
                        'Organisé par ${r.nomCreateur}${r.emailCreateur == null ? '' : ' · ${r.emailCreateur}'}',
                  ),
              ],
            ),
          ),
          if (etat.estDemandeEnAttente)
            _Alerte(
              etat.estDateRefusee
                  ? 'Vous avez refusé la date proposée. Le cabinet va vous proposer une autre date.'
                  : "Demande en attente d'approbation : le cabinet fixera la date, l'heure et la durée définitives.",
            ),
          if (etat.estEnAttenteClient)
            _Alerte(
              doisConfirmer
                  ? (etat.estDateFixee
                        ? 'Le cabinet a fixé la date de votre rendez-vous : acceptez-la ci-dessous pour le confirmer.'
                        : 'Le cabinet vous propose ce rendez-vous : acceptez-le ci-dessous pour le confirmer.')
                  : (etat.estDateFixee
                        ? 'Date proposée au client, en attente de sa confirmation.'
                        : 'En attente de la confirmation du client.'),
            ),
          if (r.enLigne && r.statut == 'confirmed' && droits.rejoindre)
            _BoutonRejoindre(rendezVous: r),
          if (!etat.estDemandeEnAttente) ...[
            const SizedBox(height: 16),
            BlocFiche(
              intitule: 'Invités',
              enfant: _Invites(
                rendezVous: r,
                etat: etat,
                idMonInvitation: peutRepondre ? invitation.id : null,
                enCours: _actionEnCours,
                surReponse: (invite, accepte, motif) => _repondre(r, etat, invite, accepte, motif),
                annuaire: annuaire ?? AnnuaireRendezVous.vide,
              ),
            ),
          ],
          if (r.statut == 'cancelled' && r.motifAnnulation != null)
            _Alerte("Motif d'annulation : ${r.motifAnnulation}", danger: true),
          if (peutTerminer)
            _Action(
              libelle: 'Terminer le rendez-vous',
              icone: Icons.task_alt_rounded,
              plein: true,
              surAppui: _actionEnCours
                  ? null
                  : () => _executer((d) => d.terminer(r.id), 'Rendez-vous marqué comme terminé.'),
            ),
          if (peutAgir && estModifiable)
            _Action(
              libelle: 'Annuler le rendez-vous',
              icone: Icons.event_busy_rounded,
              danger: true,
              surAppui: _actionEnCours ? null : () => _annuler(r),
            ),
        ],
      ),
    );
  }

  void _repondre(
    RendezVous r,
    EtatDemande etat,
    InviteRendezVous invite,
    bool accepte,
    String? motif,
  ) {
    final confirme = r.statut == 'pending' && invite.id == r.idInvitePrincipal;
    final messageRefus = confirme && r.type == 'client'
        ? (etat.estDemandeClient
              ? 'Date refusée : le cabinet va vous proposer une autre date.'
              : 'Rendez-vous décliné : il est annulé.')
        : 'Réponse envoyée : le rendez-vous est maintenu.';
    _executer(
      (d) => d.repondre(r.id, invite.id, accepte: accepte, motif: motif),
      accepte
          ? (confirme ? 'Rendez-vous accepté.' : 'Réponse enregistrée : vous participez.')
          : messageRefus,
    );
  }

  Future<void> _annuler(RendezVous r) async {
    final motif = await showDialog<String>(
      context: context,
      builder: (_) => const _FenetreMotif(
        titre: 'Annuler ce rendez-vous ?',
        explication:
            "Cette action est irréversible : un e-mail d'annulation est envoyé aux participants.",
        libelle: "Motif d'annulation (optionnel)",
        bouton: 'Annuler le rendez-vous',
        obligatoire: false,
      ),
    );
    if (motif != null) await _executer((d) => d.annuler(r.id, motif: motif), 'Rendez-vous annulé.');
  }
}

// « Rejoindre la visio », actif à l'heure de début.
class _BoutonRejoindre extends ConsumerWidget {
  const _BoutonRejoindre({required this.rendezVous});

  final RendezVous rendezVous;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final commencee = estReunionCommencee(rendezVous.debut);
    final meet = rendezVous.outilVisio == 'google_meet';
    final sansLien = meet && rendezVous.lienGoogleMeet == null;
    final libelle = sansLien
        ? 'Lien Google Meet indisponible'
        : commencee
        ? (meet ? 'Ouvrir Google Meet' : 'Rejoindre la visio')
        : '${meet ? 'Google Meet ouvert' : 'Visio ouverte'} ${libelleOuverture(rendezVous.debut)}';

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: FilledButton.icon(
        onPressed: commencee && !sansLien ? () => rejoindreVisio(context, ref, rendezVous) : null,
        icon: Icon(meet ? Icons.open_in_new_rounded : Icons.videocam_rounded),
        label: Text(libelle),
        style: FilledButton.styleFrom(
          backgroundColor: CouleursCnx.primaireVif,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

// Liste des invités, avec la réponse attendue de la personne connectée.
class _Invites extends StatelessWidget {
  const _Invites({
    required this.rendezVous,
    required this.etat,
    required this.idMonInvitation,
    required this.enCours,
    required this.surReponse,
    required this.annuaire,
  });

  final RendezVous rendezVous;
  final EtatDemande etat;
  final int? idMonInvitation;
  final bool enCours;
  final void Function(InviteRendezVous invite, bool accepte, String? motif) surReponse;

  // Noms et e-mails des comptes, comme le site web.
  final AnnuaireRendezVous annuaire;

  bool _doitRepondre(InviteRendezVous invite) =>
      idMonInvitation == invite.id &&
      (invite.reponse == 'pending' ||
          (etat.estReponseRouverte && invite.id == rendezVous.idInvitePrincipal));

  // Nom affiché : celui du compte dans l'annuaire, sinon celui reçu avec l'invitation.
  String _nom(InviteRendezVous invite) {
    final nom = annuaire.personnes[invite.idUtilisateur]?.nom ?? '';
    return nom.isNotEmpty ? nom : invite.nomAffiche;
  }

  String? _email(InviteRendezVous invite) {
    final email = annuaire.personnes[invite.idUtilisateur]?.email ?? '';
    return email.isNotEmpty ? email : invite.email;
  }

  // Membre du cabinet qui a approuvé la demande du client, affiché en tête comme sur le site.
  ({String nom, String email})? get _approbateur {
    final id = rendezVous.approuvePar;
    if (!etat.estDemandeClient || id == null) return null;
    final personne = annuaire.personnes[id];
    if (personne != null && personne.nom.isNotEmpty) {
      return (nom: personne.nom, email: personne.email);
    }
    if (id == rendezVous.idOrganisateur && rendezVous.nomOrganisateur != null) {
      return (nom: rendezVous.nomOrganisateur!, email: '');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    // Le créateur d'une demande n'apparaît pas parmi les invités, sauf s'il doit répondre.
    final affiches = rendezVous.invites
        .where(
          (i) =>
              !(etat.estDemandeClient && i.idUtilisateur == rendezVous.idCreateur) ||
              _doitRepondre(i),
        )
        .toList();
    final approbateur = _approbateur;
    if (affiches.isEmpty && approbateur == null) {
      return const Text(
        "Aucun invité pour l'instant.",
        style: TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
      );
    }

    return Column(
      children: [
        if (approbateur != null) _ligneApprobateur(approbateur),
        for (final invite in affiches) _ligne(context, invite),
      ],
    );
  }

  Widget _ligneApprobateur(({String nom, String email}) approbateur) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: CouleursCnx.fondAvatar,
            child: Text(
              FormatCnx.initiales(approbateur.nom),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: CouleursCnx.texteAvatar,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  approbateur.nom,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
                if (approbateur.email.isNotEmpty)
                  Text(
                    approbateur.email,
                    style: const TextStyle(fontSize: 11.5, color: CouleursCnx.texteSecondaire),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFF2F8F5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'A approuvé',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF077A44)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ligne(BuildContext context, InviteRendezVous invite) {
    final repond = _doitRepondre(invite);
    final confirme = rendezVous.statut == 'pending' && invite.id == rendezVous.idInvitePrincipal;
    final (fond, couleur) = switch (invite.reponse) {
      'accepted' => (const Color(0xFFF2F8F5), const Color(0xFF077A44)),
      'declined' => (const Color(0xFFFDECEC), const Color(0xFFB53434)),
      _ => (const Color(0xFFF4F6F5), const Color(0xFF6B7280)),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: CouleursCnx.fondAvatar,
                child: Text(
                  FormatCnx.initiales(_nom(invite)),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: CouleursCnx.texteAvatar,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _nom(invite),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (invite.id == rendezVous.idInvitePrincipal) ...[
                          const SizedBox(width: 6),
                          const Text(
                            'Principal',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: CouleursCnx.information,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (_email(invite) case final email? when email != _nom(invite))
                      Text(
                        email,
                        style: const TextStyle(fontSize: 11.5, color: CouleursCnx.texteSecondaire),
                      ),
                    if (invite.reponse == 'declined' && invite.motifRefus != null)
                      Text(
                        'Raison : ${invite.motifRefus}',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFFB53434)),
                      ),
                  ],
                ),
              ),
              if (!repond)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    libellesReponse[invite.reponse] ?? invite.reponse,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: couleur),
                  ),
                ),
            ],
          ),
          if (repond) ...[
            const SizedBox(height: 8),
            Text(
              confirme
                  ? (etat.estDemandeClient
                        ? 'Le cabinet a fixé la date de votre demande : votre acceptation confirme le rendez-vous.'
                        : 'Le cabinet vous propose ce rendez-vous : votre acceptation le confirme.')
                  : rendezVous.statut == 'confirmed'
                  ? 'Le rendez-vous est confirmé. Indiquez si vous y participerez.'
                  : 'Indiquez si vous participerez à ce rendez-vous.',
              style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: enCours ? null : () => surReponse(invite, true, null),
                    style: FilledButton.styleFrom(backgroundColor: CouleursCnx.primaire),
                    child: Text(confirme ? 'Accepter' : 'Je participe', maxLines: 1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: enCours ? null : () => _decliner(context, invite, confirme),
                    style: OutlinedButton.styleFrom(foregroundColor: CouleursCnx.erreur),
                    child: FittedBox(
                      child: Text(confirme ? 'Décliner' : 'Je ne pourrai pas venir'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _decliner(BuildContext context, InviteRendezVous invite, bool confirme) async {
    final effet = !confirme || rendezVous.type != 'client'
        ? "Le rendez-vous est maintenu ; l'organisateur est informé de votre réponse."
        : etat.estDemandeClient
        ? 'Le cabinet est informé de votre raison et vous proposera une autre date.'
        : 'Le rendez-vous sera annulé ; le cabinet est informé de votre raison.';
    final motif = await showDialog<String>(
      context: context,
      builder: (_) => _FenetreMotif(
        titre: confirme ? 'Décliner le rendez-vous' : 'Je ne pourrai pas venir',
        explication: effet,
        libelle: confirme ? 'Raison du refus' : 'Raison de votre absence',
        bouton: 'Envoyer ma réponse',
        obligatoire: true,
      ),
    );
    if (motif != null) surReponse(invite, false, motif);
  }
}

class _FenetreMotif extends StatefulWidget {
  const _FenetreMotif({
    required this.titre,
    required this.explication,
    required this.libelle,
    required this.bouton,
    required this.obligatoire,
  });

  final String titre;
  final String explication;
  final String libelle;
  final String bouton;
  final bool obligatoire;

  @override
  State<_FenetreMotif> createState() => _FenetreMotifState();
}

class _FenetreMotifState extends State<_FenetreMotif> {
  final _motif = TextEditingController();

  @override
  void dispose() {
    _motif.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pret = !widget.obligatoire || _motif.text.trim().isNotEmpty;
    return AlertDialog(
      title: Text(widget.titre),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.explication,
            style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
          ),
          const SizedBox(height: 12),
          Text(widget.libelle, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: _motif,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'Ex. indisponible à cette heure'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Retour')),
        TextButton(
          onPressed: pret ? () => Navigator.pop(context, _motif.text.trim()) : null,
          style: TextButton.styleFrom(foregroundColor: CouleursCnx.erreur),
          child: Text(widget.bouton),
        ),
      ],
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({required this.icone, required this.texte, this.surAppui});

  final IconData icone;
  final String texte;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: surAppui,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, size: 18, color: CouleursCnx.texteSecondaire),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                texte,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: surAppui == null ? FontWeight.w400 : FontWeight.w600,
                  color: surAppui == null ? CouleursCnx.texteCorps : CouleursCnx.primaire,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Alerte extends StatelessWidget {
  const _Alerte(this.texte, {this.danger = false});

  final String texte;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: danger ? const Color(0xFFFDECEC) : const Color(0xFFFDF3EA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: danger ? const Color(0xFFF4D3D3) : const Color(0xFFE8C9B3)),
      ),
      child: Text(
        texte,
        style: TextStyle(
          fontSize: 13,
          height: 1.4,
          color: danger ? const Color(0xFFB53434) : CouleursCnx.ambre,
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.libelle,
    required this.icone,
    required this.surAppui,
    this.plein = false,
    this.danger = false,
  });

  final String libelle;
  final IconData icone;
  final VoidCallback? surAppui;
  final bool plein;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final couleur = danger ? CouleursCnx.erreur : CouleursCnx.primaire;
    final forme = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: plein
          ? FilledButton.icon(
              onPressed: surAppui,
              icon: Icon(icone),
              label: Text(libelle),
              style: FilledButton.styleFrom(
                backgroundColor: couleur,
                minimumSize: const Size.fromHeight(46),
                shape: forme,
              ),
            )
          : OutlinedButton.icon(
              onPressed: surAppui,
              icon: Icon(icone),
              label: Text(libelle),
              style: OutlinedButton.styleFrom(
                foregroundColor: couleur,
                backgroundColor: CouleursCnx.surface,
                minimumSize: const Size.fromHeight(46),
                side: BorderSide(color: danger ? const Color(0xFFF4D3D3) : CouleursCnx.bordure),
                shape: forme,
              ),
            ),
    );
  }
}
