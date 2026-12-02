import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';

import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import 'depot_rendez_vous.dart';
import 'feuille_invitation_visio.dart';
import 'modeles_rendez_vous.dart';
import 'regles_visio.dart';

// Actions de la salle réservées à qui anime ou gère, reprises du site web
// (hooks/use-salle-visio.ts) : couper un micro, retirer un participant,
// déléguer l'animation, terminer pour tous, enregistrer, prolonger, inviter.
// L'écran fournit la salle, le rendez-vous et ce qui se passe à la sortie.
mixin ActionsAnimateurVisio<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  Room get salle;
  int get idRendezVous;
  RendezVous? get rendezVous;
  AnnuaireRendezVous get annuaire;
  ValueNotifier<int?> get coAnimateur;
  String nomParticipant(Participant participant);
  void sortir(FinVisio fin);
  void quandFinProlongee(DateTime fin);

  bool enregistre = false;
  String? idEnregistrement;
  bool enregistrementOccupe = false;
  bool enProlongation = false;
  // Dernière délégation reçue, pour ne pas annoncer deux fois la même.
  String? derniereDelegation;

  DepotRendezVous get _depot => ref.read(depotRendezVousProvider);

  void _signaler(Resultat<Object?> resultat, String succes) {
    if (!mounted) return;
    switch (resultat) {
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
      case Succes():
        afficherMessage(context, succes);
    }
  }

  Future<bool> _confirmer(String titre, {String? texte, required String action}) async {
    final reponse = await showDialog<bool>(
      context: context,
      builder: (contexte) => AlertDialog(
        title: Text(titre),
        content: texte == null ? null : Text(texte),
        actions: [
          TextButton(onPressed: () => Navigator.pop(contexte, false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(contexte, true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFB53434)),
            child: Text(action),
          ),
        ],
      ),
    );
    return reponse == true;
  }

  int? compteDe(RemoteParticipant p) => idCompteParticipant(
    identite: p.identity,
    nom: p.name,
    annuaire: annuaire,
    invites: rendezVous?.invites ?? const [],
  );

  Future<void> couperMicroDe(RemoteParticipant p) async {
    final piste = p.audioTrackPublications
        .where((t) => t.source == TrackSource.microphone)
        .firstOrNull;
    if (piste == null) return;
    final resultat = await _depot.couperMicroParticipant(idRendezVous, p.identity, piste.sid);
    _signaler(resultat, 'Micro de ${nomParticipant(p)} coupé.');
  }

  Future<void> retirer(RemoteParticipant p) async {
    final nom = nomParticipant(p);
    if (!await _confirmer('Retirer $nom de la salle ?', action: 'Retirer')) return;
    final resultat = await _depot.retirerParticipant(idRendezVous, p.identity);
    _signaler(resultat, '$nom a été retiré de la salle.');
  }

  // Donne ou reprend les droits d'animation, puis le diffuse aux participants
  // pour que le co-animateur le voie aussitôt (mêmes canaux que le site).
  Future<void> basculerAnimation(RemoteParticipant p) async {
    final idCompte = compteDe(p);
    if (idCompte == null) return;
    final suivant = coAnimateur.value == idCompte ? null : idCompte;
    final resultat = await _depot.deleguerAnimation(idRendezVous, suivant);
    final nom = nomParticipant(p);
    if (resultat is Succes) {
      coAnimateur.value = suivant;
      final message = suivant == null ? '' : '$suivant';
      derniereDelegation = message;
      final local = salle.localParticipant;
      try {
        await local?.publishData(utf8.encode(message), reliable: true, topic: sujetAnimationVisio);
        await local?.sendText(message, options: SendTextOptions(topic: sujetAnimationVisio));
      } catch (_) {
        // La délégation est enregistrée ; les autres la verront en rechargeant.
      }
      ref.invalidate(detailRendezVousProvider(idRendezVous));
    }
    _signaler(
      resultat,
      suivant == null
          ? "$nom n'a plus les droits d'animation."
          : '$nom peut maintenant couper un micro, retirer un participant et terminer la réunion.',
    );
  }

  Future<void> terminerPourTous() async {
    final confirme = await _confirmer(
      'Terminer la réunion pour tous les participants ?',
      texte: 'Tous les participants sortiront de la salle.',
      action: 'Terminer pour tous',
    );
    if (!confirme) return;
    final resultat = await _depot.terminerPourTous(idRendezVous);
    if (resultat case Echec(:final erreur)) {
      if (mounted) afficherMessage(context, erreur.message, erreur: true);
      return;
    }
    sortir(FinVisio.termineePourTous);
  }

  Future<void> basculerEnregistrement() async {
    if (enregistrementOccupe) return;
    if (!enregistre) {
      final confirme = await _confirmer(
        'Enregistrer la réunion ?',
        texte:
            "L'audio et la vidéo de la salle seront enregistrés jusqu'à ce que vous arrêtiez "
            "l'enregistrement. Tous les participants verront un badge « Enregistrement ». "
            'Le fichier sera ensuite ajouté aux documents du rendez-vous.',
        action: 'Enregistrer',
      );
      if (!confirme) return;
    }
    setState(() => enregistrementOccupe = true);
    if (enregistre) {
      final resultat = await _depot.arreterEnregistrement(idRendezVous, idEnregistrement);
      if (!mounted) return;
      if (resultat is Succes) {
        enregistre = false;
        idEnregistrement = null;
        afficherMessage(
          context,
          'Enregistrement arrêté — le fichier apparaîtra dans les documents du rendez-vous.',
        );
      } else if (!salle.isRecording) {
        enregistre = false;
        idEnregistrement = null;
        afficherMessage(
          context,
          "La salle n'enregistre plus, mais le serveur CNX-LINK considère toujours l'enregistrement "
          'comme en cours. Il doit être débloqué par l’administrateur technique.',
          erreur: true,
        );
      } else if (resultat case Echec(:final erreur)) {
        afficherMessage(context, erreur.message, erreur: true);
      }
    } else {
      final resultat = await _depot.demarrerEnregistrement(idRendezVous);
      if (!mounted) return;
      switch (resultat) {
        case Succes(donnee: (idEnregistrement: final id, dejaEnCours: true)):
          enregistre = true;
          idEnregistrement = id;
          afficherMessage(
            context,
            'Un enregistrement est déjà en cours pour ce rendez-vous. '
            "Appuyez de nouveau pour l'arrêter.",
          );
        case Succes(donnee: (idEnregistrement: final id, dejaEnCours: false)):
          enregistre = true;
          idEnregistrement = id;
          afficherMessage(context, 'Enregistrement démarré.');
        case Echec(:final erreur):
          afficherMessage(context, erreur.message, erreur: true);
      }
    }
    if (mounted) setState(() => enregistrementOccupe = false);
  }

  Future<void> prolonger(int minutes) async {
    if (enProlongation) return;
    setState(() => enProlongation = true);
    final resultat = await _depot.prolonger(idRendezVous, minutes);
    if (resultat case Succes(donnee: final fin?)) {
      quandFinProlongee(fin);
      // Diffusé : le compte à rebours des participants suit aussitôt.
      try {
        await salle.localParticipant?.publishData(
          utf8.encode(fin.toUtc().toIso8601String()),
          reliable: true,
          topic: sujetFinVisio,
        );
      } catch (_) {
        // Les autres verront la nouvelle fin au prochain rechargement.
      }
    }
    ref.invalidate(detailRendezVousProvider(idRendezVous));
    if (!mounted) return;
    setState(() => enProlongation = false);
    _signaler(resultat, 'Réunion prolongée de $minutes minutes.');
  }

  Future<void> inviter() async {
    final r = rendezVous;
    if (r == null) return;
    final dejaInvites = {for (final i in r.invites) ?i.idUtilisateur};
    final interne = r.type == 'internal';
    final choix = await choisirInviteVisio(
      context,
      personnes: [
        for (final p in annuaire.personnes.values)
          if (!dejaInvites.contains(p.id) && (!interne || p.estInterne)) p,
      ]..sort((a, b) => a.nom.compareTo(b.nom)),
      emailExterneAutorise: !interne,
    );
    if (choix == null) return;
    final resultat = await _depot.ajouterInvite(
      idRendezVous,
      idUtilisateur: choix.idUtilisateur,
      email: choix.email,
      nom: choix.nom,
    );
    final nom = choix.idUtilisateur != null
        ? annuaire.personnes[choix.idUtilisateur]?.nom ?? 'Le participant'
        : choix.nom ?? choix.email ?? 'Le participant';
    if (resultat is Succes) ref.invalidate(detailRendezVousProvider(idRendezVous));
    _signaler(resultat, '$nom est invité — il peut rejoindre la salle.');
  }
}
