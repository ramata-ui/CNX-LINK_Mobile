import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/etats_affichage.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/depot_pipeline.dart';
import 'demande_requete.dart';
import 'depot_mes_demandes.dart';
import 'modeles_mes_demandes.dart';
import 'regles_mes_demandes.dart';
import 'widgets/carte_plateforme.dart';
import 'widgets/elements_mes_demandes.dart';
import 'widgets/haut_detail_domaine.dart';
import 'widgets/offres_domaine.dart';
import 'widgets/repartition_domaine.dart';

// Détail d'un domaine de capacités (maquette « 37 ») : haut vert clair avec les
// chiffres, puis répartition dans le pipeline, description, offres en cours et
// offres du domaine, plateformes associées ; « Projets liés » et « Demande de
// support » en bas.
class EcranDetailDomaine extends ConsumerWidget {
  const EcranDetailDomaine({super.key, required this.idDomaine});

  final int idDomaine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogue = ref.watch(catalogueCapacitesProvider);
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    return Scaffold(
      backgroundColor: Colors.white,
      body: AffichageAsynchrone(
        formeChargement: FormeSquelette.fiche,
        valeur: catalogue,
        surReessai: () => ref.invalidate(catalogueCapacitesProvider),
        contenu: (catalogue) {
          final domaine = catalogue.domaines.where((d) => d.id == idDomaine).firstOrNull;
          if (domaine == null || utilisateur == null) {
            return const AffichageVide(
              titre: 'Domaine introuvable',
              texte: "Ce domaine n'est plus publié.",
            );
          }
          return _Contenu(catalogue: catalogue, domaine: domaine);
        },
      ),
    );
  }
}

class _Contenu extends ConsumerWidget {
  const _Contenu({required this.catalogue, required this.domaine});

  final CatalogueCapacites catalogue;
  final DomaineCapacite domaine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value!;
    final affaires = ref.watch(affairesProvider);
    final peutEngager = utilisateur.peut('client.home.domains.engage');
    final plateformes = [
      for (final id in domaine.idsPlateformes) ...catalogue.plateformes.where((p) => p.id == id),
    ];

    return Column(
      children: [
        HautDetailDomaine(
          domaine: domaine,
          surRetour: () => context.pop(),
          surEngager: !domaine.estEngage && peutEngager
              ? () => demander(context, ref, demandeEngagement(domaine))
              : null,
          surExpliquer: () => _expliquerEngagement(context),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
            children: [
              RepartitionDomaine(
                repartition: affaires.isLoading
                    ? null
                    : repartitionDomaine(domaine, affaires.value ?? const []),
              ),
              if (domaine.description.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  domaine.description,
                  style: const TextStyle(fontSize: 14.5, height: 1.6, color: Color(0xFF3B4256)),
                ),
              ],
              const SizedBox(height: 18),
              OffresDomaine(
                domaine: domaine,
                idsOffresEnCours: catalogue.idsOffresEnCours,
                utilisateur: utilisateur,
              ),
              if (plateformes.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text('PLATEFORMES ASSOCIÉES', style: styleTitreSectionDemandes),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final p in plateformes) EtiquettePlateforme(p.nom)],
                ),
              ],
            ],
          ),
        ),
        _BoutonsBas(
          surProjets: () => context.go(Routes.pipeline),
          surSupport: peutEngager ? () => demander(context, ref, demandeSupport(domaine)) : null,
        ),
      ],
    );
  }

  void _expliquerEngagement(BuildContext context) => showDialog<void>(
    context: context,
    builder: (contexte) => AlertDialog(
      backgroundColor: Colors.white,
      icon: const Icon(Icons.info_outline_rounded, color: CouleursCnx.primaire),
      title: const Text(
        "S'engager sur un domaine",
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      content: const Text(
        "S'engager sur ce domaine, c'est signaler votre intérêt pour qu'on démarre ensemble un projet orienté vers ce domaine — un membre de l'équipe CNX 4.0 vous recontactera.",
        style: TextStyle(fontSize: 13.5, height: 1.5),
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.of(contexte).pop(), child: const Text('Compris')),
      ],
    ),
  );
}

class _BoutonsBas extends StatelessWidget {
  const _BoutonsBas({required this.surProjets, required this.surSupport});

  final VoidCallback surProjets;
  final VoidCallback? surSupport;

  @override
  Widget build(BuildContext context) {
    const texte = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
        child: Row(
          children: [
            Expanded(
              flex: 10,
              child: SizedBox(
                height: 50,
                child: OutlinedButton(
                  onPressed: surProjets,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: CouleursCnx.texte,
                    side: const BorderSide(color: CouleursDemandes.bordure),
                    shape: const StadiumBorder(),
                    textStyle: texte,
                  ),
                  child: const Text('Projets liés'),
                ),
              ),
            ),
            if (surSupport != null) ...[
              const SizedBox(width: 10),
              Expanded(
                flex: 13,
                child: SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: surSupport,
                    style: FilledButton.styleFrom(
                      backgroundColor: CouleursCnx.primaire,
                      shape: const StadiumBorder(),
                      textStyle: texte,
                    ),
                    child: const Text('Demande de support', textAlign: TextAlign.center),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
