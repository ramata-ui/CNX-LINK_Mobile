import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/navigation/ouverture_liens.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/navigation/routeur.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import 'contenu_visites.dart';
import 'depot_progression_visites.dart';
import 'modeles_visite.dart';
import 'regles_visite.dart';

// État des visites guidées pour le compte connecté : progression, visite en
// cours, accueil à proposer, invitation d'un écran et liste « Visites guidées ».
class EtatVisites {
  const EtatVisites({
    this.pret = false,
    this.progression = const {},
    this.disponibles = const [],
    this.active,
    this.etapes = const [],
    this.index = 0,
    this.accueil,
    this.invitation,
    this.listeOuverte = false,
  });

  final bool pret;
  final ProgressionVisites progression;
  final List<VisiteGuidee> disponibles;
  final VisiteGuidee? active;
  final List<EtapeVisite> etapes;
  final int index;
  final DecisionAccueil? accueil;
  final VisiteGuidee? invitation;
  final bool listeOuverte;

  EtapeVisite? get etape => active == null || etapes.isEmpty ? null : etapes[index];

  VisiteGuidee? get visiteAccueil =>
      disponibles.where((v) => v.nature == NatureVisite.accueil).firstOrNull;

  // Une fenêtre (accueil, visite, liste) est à l'écran : rien d'autre ne s'ouvre.
  bool get estOccupe => active != null || accueil != null || listeOuverte;

  EtatVisites copie({
    bool? pret,
    ProgressionVisites? progression,
    List<VisiteGuidee>? disponibles,
    VisiteGuidee? Function()? active,
    List<EtapeVisite>? etapes,
    int? index,
    DecisionAccueil? Function()? accueil,
    VisiteGuidee? Function()? invitation,
    bool? listeOuverte,
  }) => EtatVisites(
    pret: pret ?? this.pret,
    progression: progression ?? this.progression,
    disponibles: disponibles ?? this.disponibles,
    active: active == null ? this.active : active(),
    etapes: etapes ?? this.etapes,
    index: index ?? this.index,
    accueil: accueil == null ? this.accueil : accueil(),
    invitation: invitation == null ? this.invitation : invitation(),
    listeOuverte: listeOuverte ?? this.listeOuverte,
  );
}

class ControleurVisites extends Notifier<EtatVisites> {
  Utilisateur? _utilisateur;
  bool _repriseProposee = false;

  // Guides déjà proposés pendant ce lancement de l'application.
  final _invitationsVues = <String>{};

  @override
  EtatVisites build() {
    _utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final utilisateur = _utilisateur;
    if (utilisateur != null) unawaited(_charger(utilisateur));
    return const EtatVisites();
  }

  bool _peut(String privilege) => _utilisateur?.peut(privilege) ?? false;

  Future<void> _charger(Utilisateur utilisateur) async {
    final progression = await ref.read(depotProgressionVisitesProvider).lire(utilisateur.id);
    if (_utilisateur?.id != utilisateur.id) return;
    final disponibles = visitesDisponibles(listeVisites, _peut);
    state = EtatVisites(pret: true, progression: progression, disponibles: disponibles);
    final accueil = state.visiteAccueil;
    if (accueil == null) return;
    final decision = deciderAccueil(
      progression[accueil.id],
      accueil,
      repriseDejaProposee: _repriseProposee,
    );
    if (decision?.nature == NatureAccueil.reprise) _repriseProposee = true;
    state = state.copie(accueil: () => decision);
  }

  Future<void> _enregistrer(VisiteGuidee visite, StatutVisite statut, int etape) async {
    final progression = {
      ...state.progression,
      visite.id: EnregistrementVisite(
        statut: statut,
        etape: etape,
        version: visite.version,
        misAJourLe: DateTime.now(),
      ),
    };
    state = state.copie(progression: progression);
    final utilisateur = _utilisateur;
    if (utilisateur != null) {
      await ref.read(depotProgressionVisitesProvider).enregistrer(utilisateur.id, progression);
    }
  }

  void demarrer(String idVisite, {int etapeDepart = 0}) {
    final visite = state.disponibles.where((v) => v.id == idVisite).firstOrNull;
    if (visite == null) return;
    final etapes = etapesAutorisees(visite, _peut);
    final index = etapeDepart.clamp(0, etapes.length - 1);
    state = state.copie(
      active: () => visite,
      etapes: etapes,
      index: index,
      accueil: () => null,
      invitation: () => null,
      listeOuverte: false,
    );
    _allerSurLEcran(visite.chemin);
    unawaited(_enregistrer(visite, StatutVisite.enCours, index));
  }

  // Guide d'un écran : on va sur cet écran. Visite générale : elle se déroule
  // là où l'on est (comme sur le site), sauf sur une page sans barre du bas.
  void _allerSurLEcran(String? chemin) {
    final routeur = ref.read(routeurProvider);
    final actuel = routeur.routerDelegate.currentConfiguration.uri.path;
    final cible = chemin ?? (_onglets.contains(actuel) ? actuel : Routes.tableauDeBord);
    if (actuel != cible) allerVersEcran(routeur, cible);
  }

  static const _onglets = {
    Routes.tableauDeBord,
    Routes.pipeline,
    Routes.rendezVous,
    Routes.documents,
    Routes.profil,
  };

  void allerA(int index) {
    final visite = state.active;
    if (visite == null || index < 0 || index >= state.etapes.length) return;
    state = state.copie(index: index);
    unawaited(_enregistrer(visite, StatutVisite.enCours, index));
  }

  void suivant() => state.index >= state.etapes.length - 1 ? terminer() : allerA(state.index + 1);

  void precedent() => allerA(state.index - 1);

  void terminer() => _fermer(StatutVisite.terminee);

  // « Ignorer la visite » : elle ne sera plus proposée d'elle-même.
  void ignorer() => _fermer(StatutVisite.ignoree);

  void _fermer(StatutVisite statut) {
    final visite = state.active;
    if (visite == null) return;
    final etape = state.index;
    state = state.copie(active: () => null, etapes: const [], index: 0);
    unawaited(_enregistrer(visite, statut, etape));
  }

  // Fenêtre d'accueil : démarrer (ou reprendre), sinon la mettre de côté.
  void repondreAccueil({required bool demarrerVisite}) {
    final decision = state.accueil;
    final visite = state.visiteAccueil;
    state = state.copie(accueil: () => null);
    if (decision == null || visite == null) return;
    if (demarrerVisite) {
      demarrer(visite.id, etapeDepart: decision.etape);
    } else if (decision.nature != NatureAccueil.reprise) {
      // « Explorer par moi-même » : la visite reste dans « Visites guidées ».
      unawaited(_enregistrer(visite, StatutVisite.ignoree, 0));
    }
  }

  // Premier passage sur un écran qui a son guide : invitation discrète.
  void surEcran(String chemin) {
    if (!state.pret || state.estOccupe) return;
    final visite = visiteDeLEcran(state.disponibles, chemin);
    final aInviter =
        visite != null &&
        !_invitationsVues.contains(visite.id) &&
        estReglee(state.progression[idVisiteAccueil], state.visiteAccueil) &&
        doitInviterModule(state.progression[visite.id], visite);
    if (aInviter) _invitationsVues.add(visite.id);
    if (state.invitation?.id != visite?.id) {
      state = state.copie(invitation: () => aInviter ? visite : null);
    }
  }

  void repondreInvitation({required bool decouvrir}) {
    final visite = state.invitation;
    state = state.copie(invitation: () => null);
    if (visite == null) return;
    if (decouvrir) {
      demarrer(visite.id);
    } else {
      unawaited(_enregistrer(visite, StatutVisite.ignoree, 0));
    }
  }

  void ouvrirListe() => state = state.copie(listeOuverte: true, invitation: () => null);

  void fermerListe() => state = state.copie(listeOuverte: false);
}

final controleurVisitesProvider = NotifierProvider<ControleurVisites, EtatVisites>(
  ControleurVisites.new,
);
