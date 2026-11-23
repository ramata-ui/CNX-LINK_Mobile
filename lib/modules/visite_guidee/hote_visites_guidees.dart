import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../noyau/navigation/routeur.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import 'controleur_visites.dart';
import 'regles_visite.dart';
import 'widgets/dialogue_accueil_visite.dart';
import 'widgets/feuille_visites_guidees.dart';
import 'widgets/invitation_module.dart';
import 'widgets/surcouche_visite.dart';

// Couches des visites guidées, au-dessus de toutes les pages (comme le
// fournisseur du site) : accueil, invitation d'un écran, visite en cours et
// fenêtre « Visites guidées ». Suit l'écran affiché pour les invitations.
class HoteVisitesGuidees extends ConsumerStatefulWidget {
  const HoteVisitesGuidees({super.key});

  @override
  ConsumerState<HoteVisitesGuidees> createState() => _HoteVisitesGuideesState();
}

class _HoteVisitesGuideesState extends ConsumerState<HoteVisitesGuidees> {
  late final GoRouter _routeur = ref.read(routeurProvider);

  @override
  void initState() {
    super.initState();
    _routeur.routerDelegate.addListener(_surNavigation);
  }

  @override
  void dispose() {
    _routeur.routerDelegate.removeListener(_surNavigation);
    super.dispose();
  }

  // L'écran est lu une fois la nouvelle page affichée : lu plus tôt, il peut
  // encore être celui d'avant, et l'invitation viserait le mauvais écran.
  void _surNavigation() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final chemin = _routeur.routerDelegate.currentConfiguration.uri.path;
      ref.read(controleurVisitesProvider.notifier).surEcran(chemin);
    });
  }

  // Couche propre : les info-bulles des boutons ont besoin d'un Overlay, absent
  // au-dessus du routeur.
  late final _entree = OverlayEntry(builder: (_) => const _CouchesVisites());

  @override
  Widget build(BuildContext context) => Overlay(initialEntries: [_entree]);
}

class _CouchesVisites extends ConsumerWidget {
  const _CouchesVisites();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(controleurVisitesProvider);
    final controleur = ref.read(controleurVisitesProvider.notifier);
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    if (utilisateur == null || !etat.pret) return const SizedBox.shrink();
    final accueil = etat.visiteAccueil;
    final decision = etat.accueil;
    final invitation = etat.invitation;

    return Stack(
      children: [
        if (invitation != null && !etat.estOccupe)
          Positioned(
            left: 12,
            right: 12,
            bottom: MediaQuery.paddingOf(context).bottom + 84,
            child: InvitationModule(
              visite: invitation,
              nombreEtapes: etapesAutorisees(invitation, utilisateur.peut).length,
              surReponse: (decouvrir) => controleur.repondreInvitation(decouvrir: decouvrir),
            ),
          ),
        const SurcoucheVisite(),
        if (decision != null && accueil != null)
          Positioned.fill(
            child: DialogueAccueilVisite(
              decision: decision,
              prenom: utilisateur.prenom,
              nombreEtapes: etapesAutorisees(accueil, utilisateur.peut).length,
              peut: utilisateur.peut,
              surReponse: (demarrer) => controleur.repondreAccueil(demarrerVisite: demarrer),
            ),
          ),
        if (etat.listeOuverte)
          Positioned.fill(
            child: FeuilleVisitesGuidees(
              visites: etat.disponibles,
              progression: etat.progression,
              surLancer: controleur.demarrer,
              surFermer: controleur.fermerListe,
            ),
          ),
      ],
    );
  }
}
