import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/etats_affichage.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/depot_pipeline.dart';
import '../support/depot_support.dart';
import '../support/modeles_support.dart';
import '../support/regles_support.dart' show OngletRequetes;
import '../visite_guidee/cible_visite.dart';
import 'demande_requete.dart';
import 'depot_mes_demandes.dart';
import 'modeles_mes_demandes.dart';
import 'regles_mes_demandes.dart';
import 'widgets/accueil_mes_demandes.dart';
import 'widgets/action_plateforme.dart';
import 'widgets/carte_chemise_domaine.dart';
import 'widgets/carte_plateforme.dart';
import 'widgets/elements_mes_demandes.dart';

// Mes demandes, l'accueil client du site web (fonctionnalites/accueil), selon
// les maquettes « 35 » et « 36 » : fond blanc, grand « Bonjour », onglets
// Domaines / Plateformes, domaines en cartes-chemises qui ouvrent leur détail,
// plateformes en cartes avec leur action.

enum _Onglet { domaines, plateformes }

class EcranMesDemandes extends ConsumerStatefulWidget {
  const EcranMesDemandes({super.key});

  @override
  ConsumerState<EcranMesDemandes> createState() => _EcranMesDemandesState();
}

class _EcranMesDemandesState extends ConsumerState<EcranMesDemandes> {
  _Onglet? _onglet;

  Future<void> _recharger() async {
    ref.invalidate(mesAccesPlateformesProvider);
    ref.invalidate(etatCnxOneProvider);
    ref.invalidate(requetesProvider);
    ref.invalidate(affairesProvider);
    ref.invalidate(catalogueCapacitesProvider);
    await ref.read(catalogueCapacitesProvider.future);
  }

  void _retour() => context.canPop() ? context.pop() : context.go(Routes.tableauDeBord);

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final catalogue = ref.watch(catalogueCapacitesProvider);
    final onglets = [
      if (utilisateur?.peut('client.home.domains') ?? false) _Onglet.domaines,
      if (utilisateur?.peut('client.home.platforms') ?? false) _Onglet.plateformes,
    ];
    final onglet = onglets.contains(_onglet) ? _onglet! : onglets.firstOrNull;

    return Scaffold(
      backgroundColor: Colors.white,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: CouleursDemandes.halo),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _Haut(
                surRetour: _retour,
                surNouvelle: (utilisateur?.peut('client.home.request') ?? false)
                    ? () => demander(context, ref, const PreRemplissageRequete())
                    : null,
              ),
              Expanded(
                child: utilisateur == null
                    ? const AffichageChargement(forme: FormeSquelette.cartes)
                    : onglet == null
                    ? const AffichageVide(
                        titre: 'Mes demandes indisponibles',
                        texte: "Votre compte n'a accès à aucune rubrique de Mes demandes.",
                      )
                    : AffichageAsynchrone(
                        formeChargement: FormeSquelette.cartes,
                        valeur: catalogue,
                        surReessai: () => ref.invalidate(catalogueCapacitesProvider),
                        contenu: (catalogue) => RefreshIndicator(
                          color: CouleursCnx.primaire,
                          onRefresh: _recharger,
                          child: _Liste(
                            catalogue: catalogue,
                            utilisateur: utilisateur,
                            onglet: onglet,
                            onglets: onglets,
                            surOnglet: (o) => setState(() => _onglet = o),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Haut extends StatelessWidget {
  const _Haut({required this.surRetour, required this.surNouvelle});

  final VoidCallback surRetour;
  final VoidCallback? surNouvelle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          BoutonCarreDemandes(
            icone: Icons.arrow_back_rounded,
            libelle: 'Retour',
            surAppui: surRetour,
          ),
          const Spacer(),
          if (surNouvelle != null)
            CibleVisite(
              nom: 'actions-page',
              child: BoutonNouvelleRequete(surAppui: surNouvelle!),
            ),
        ],
      ),
    );
  }
}

class _Liste extends ConsumerWidget {
  const _Liste({
    required this.catalogue,
    required this.utilisateur,
    required this.onglet,
    required this.onglets,
    required this.surOnglet,
  });

  final CatalogueCapacites catalogue;
  final Utilisateur utilisateur;
  final _Onglet onglet;
  final List<_Onglet> onglets;
  final ValueChanged<_Onglet> surOnglet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requetes = ref.watch(requetesProvider).value ?? const <RequeteSupport>[];
    final statuts = _statutsPlateformes(ref);
    final engages = catalogue.domaines.where((d) => d.estEngage).length;
    final actives = statuts.values.where((s) => s == StatutPlateforme.actif).length;
    final (ligne1, ligne2) = switch (onglet) {
      _Onglet.domaines => (
        pluriel(engages, 'domaine'),
        '${engages > 1 ? 'engagés' : 'engagé'} sur ${catalogue.domaines.length}',
      ),
      _Onglet.plateformes => (
        pluriel(actives, 'plateforme'),
        '${actives > 1 ? 'actives' : 'active'} sur ${catalogue.plateformes.length}',
      ),
    };

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 32),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: TitreAccueilDemandes(prenom: utilisateur.prenom, ligne1: ligne1, ligne2: ligne2),
        ),
        const SizedBox(height: 18),
        if (onglet == _Onglet.domaines) ...[
          LigneOffresEnCours(
            nombre: nombreOffresEnCours(catalogue, requetes),
            surAppui: () => context.push(Routes.versRequetes(onglet: OngletRequetes.soumises.name)),
          ),
          const SizedBox(height: 16),
        ],
        if (onglets.length > 1) ...[
          CibleVisite(
            nom: 'onglets-accueil',
            child: OngletsDemandes(
              libelles: [
                for (final o in onglets) o == _Onglet.domaines ? 'Domaines' : 'Plateformes',
              ],
              actif: onglets.indexOf(onglet),
              surChoix: (index) => surOnglet(onglets[index]),
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (onglet == _Onglet.domaines)
          catalogue.domaines.isEmpty
              ? const AffichageVide(
                  titre: 'Aucun domaine',
                  texte: "Aucun domaine de capacités n'est publié pour le moment.",
                )
              : GrilleDomaines(
                  domaines: catalogue.domaines,
                  surAppui: utilisateur.peut('client.home.domains.detail')
                      ? (d) => context.push(Routes.versDetailDomaine(d.id))
                      : null,
                )
        else if (catalogue.plateformes.isEmpty)
          const AffichageVide(
            titre: 'Aucune plateforme',
            texte: "Aucune plateforme n'est publiée pour le moment.",
          )
        else
          for (final p in catalogue.plateformes) ...[
            CartePlateforme(
              plateforme: p,
              statut: statuts[p.id]!,
              surDetail: utilisateur.peut('client.home.platforms.detail')
                  ? () => _ouvrirPlateforme(context, p, statuts[p.id]!)
                  : null,
              action: ActionPlateforme(
                plateforme: p,
                statut: statuts[p.id]!,
                utilisateur: utilisateur,
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Map<int, StatutPlateforme> _statutsPlateformes(WidgetRef ref) {
    final acces = ref.watch(mesAccesPlateformesProvider).value ?? const {};
    final cnxOneActif = ref.watch(etatCnxOneProvider).value?.actif ?? false;
    return {
      for (final p in catalogue.plateformes)
        p.id: statutPlateforme(p, acces: acces, cnxOneActif: cnxOneActif),
    };
  }

  void _ouvrirPlateforme(BuildContext context, PlateformeCnx plateforme, StatutPlateforme statut) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (_) => DetailPlateforme(
          plateforme: plateforme,
          statut: statut,
          avecAction: ActionPlateforme.aUneAction(plateforme, statut),
          action: ActionPlateforme(
            plateforme: plateforme,
            statut: statut,
            utilisateur: utilisateur,
            pleineLargeur: true,
          ),
        ),
      );
}
