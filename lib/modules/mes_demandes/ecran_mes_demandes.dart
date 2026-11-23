import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/messages.dart';
import '../../composants/pastille_statut.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/configuration/environnement.dart';
import '../../noyau/format/texte_html.dart';
import '../../noyau/navigation/ouverture_liens.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/depot_pipeline.dart';
import '../pipeline/modeles_pipeline.dart';
import '../pipeline/regles_pipeline.dart' as pipeline;
import '../support/depot_support.dart';
import '../support/modeles_support.dart';
import '../support/regles_support.dart' as support;
import '../visite_guidee/cible_visite.dart';
import 'depot_mes_demandes.dart';
import 'modeles_mes_demandes.dart';
import 'regles_mes_demandes.dart';

// Mes demandes, l'accueil client du site web (fonctionnalites/accueil) : les
// domaines de capacités et les plateformes digitales, chacun en cartes qui
// ouvrent un détail. Toutes les demandes (accès, offre, engagement, support)
// ouvrent une nouvelle requête pré-remplie.

enum _Onglet { domaines, plateformes }

const _vert = Color(0xFF099955);
const _grisTitre = Color(0xFF8D97A5);
const _styleSurtitre = TextStyle(
  fontSize: 11.5,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.2,
  color: _vert,
);
const _styleTitreSection = TextStyle(
  fontSize: 11,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.1,
  color: _grisTitre,
);

PastilleStatut _pastilleActive(String libelle) =>
    PastilleStatut(libelle: libelle, fond: const Color(0xFFEEF8F3), texte: const Color(0xFF077A44));
PastilleStatut _pastilleAlerte(String libelle) =>
    PastilleStatut(libelle: libelle, fond: const Color(0xFFFEF0E6), texte: const Color(0xFFB54708));
PastilleStatut _pastilleNeutre(String libelle) =>
    PastilleStatut(libelle: libelle, fond: const Color(0xFFF1F2F4), texte: const Color(0xFF4B5563));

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
      backgroundColor: CouleursCnx.surface,
      body: Column(
        children: [
          Entete(
            titre: 'Mes demandes',
            avecRetour: true,
            action: (utilisateur?.peut('client.home.request') ?? false)
                ? CibleVisite(
                    nom: 'actions-page',
                    child: BoutonRond(
                      icone: Icons.add_rounded,
                      libelle: 'Nouvelle requête',
                      surAppui: () => demander(context, ref, const PreRemplissageRequete()),
                    ),
                  )
                : null,
          ),
          if (onglets.length > 1)
            CibleVisite(
              nom: 'onglets-accueil',
              child: Row(
                children: [
                  for (final o in onglets)
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _onglet = o),
                        child: Container(
                          height: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: o == onglet ? _vert : CouleursCnx.bordure,
                                width: o == onglet ? 2.5 : 1,
                              ),
                            ),
                          ),
                          child: Text(
                            o == _Onglet.domaines ? 'Capability Domains' : 'CNX Digital Platform',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: o == onglet ? CouleursCnx.texte : _grisTitre,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: onglet == null || utilisateur == null
                ? (utilisateur == null
                      ? const AffichageChargement(forme: FormeSquelette.cartes)
                      : const AffichageVide(
                          titre: 'Mes demandes indisponibles',
                          texte: "Votre compte n'a accès à aucune rubrique de Mes demandes.",
                        ))
                : AffichageAsynchrone(
                    formeChargement: FormeSquelette.cartes,
                    valeur: catalogue,
                    surReessai: () => ref.invalidate(catalogueCapacitesProvider),
                    contenu: (catalogue) => RefreshIndicator(
                      color: CouleursCnx.primaire,
                      onRefresh: _recharger,
                      child: onglet == _Onglet.domaines
                          ? _ListeDomaines(catalogue: catalogue, utilisateur: utilisateur)
                          : _ListePlateformes(catalogue: catalogue, utilisateur: utilisateur),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// Ouvre une nouvelle requête pré-remplie ; au retour, le catalogue et les demandes sont relus.
Future<void> demander(BuildContext context, WidgetRef ref, PreRemplissageRequete demande) async {
  await context.push(Routes.nouvelleRequete, extra: demande);
  ref.invalidate(catalogueCapacitesProvider);
  ref.invalidate(requetesProvider);
}

// ——— Domaines de capacités ———

class _ListeDomaines extends ConsumerWidget {
  const _ListeDomaines({required this.catalogue, required this.utilisateur});

  final CatalogueCapacites catalogue;
  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final affaires = ref.watch(affairesProvider);
    final repartitionChargee = !affaires.isLoading;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      children: [
        const Text('DOMAINES DE CAPACITÉS', style: _styleSurtitre),
        const SizedBox(height: 4),
        const Text(
          'Touchez un domaine pour voir son détail.',
          style: TextStyle(fontSize: 12.5, color: _grisTitre),
        ),
        const SizedBox(height: 14),
        if (catalogue.domaines.isEmpty)
          const AffichageVide(
            titre: 'Aucun domaine',
            texte: "Aucun domaine de capacités n'est publié pour le moment.",
          ),
        for (final domaine in catalogue.domaines) ...[
          _CarteDomaine(
            domaine: domaine,
            repartition: repartitionChargee
                ? repartitionDomaine(domaine, affaires.value ?? const [])
                : null,
            peutDetail: utilisateur.peut('client.home.domains.detail'),
            surDetail: () => _ouvrirDomaine(context, domaine),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  void _ouvrirDomaine(BuildContext context, DomaineCapacite domaine) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _DetailDomaine(idDomaine: domaine.id),
  );
}

class _IconeDomaine extends StatelessWidget {
  const _IconeDomaine({required this.domaine, this.taille = 48});

  final DomaineCapacite domaine;
  final double taille;

  @override
  Widget build(BuildContext context) {
    final accent = couleurDomaine(domaine.couleur);
    return Container(
      width: taille,
      height: taille,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(taille / 4),
      ),
      child: domaine.urlImageIcone != null
          ? Image.network(
              domaine.urlImageIcone!,
              width: taille * 0.46,
              height: taille * 0.46,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  Icon(iconeDomaine(domaine.icone), size: taille * 0.46, color: accent),
            )
          : Icon(iconeDomaine(domaine.icone), size: taille * 0.46, color: accent),
    );
  }
}

// Carte d'un domaine sur un dégradé de sa couleur ; chaque nombre de la répartition ouvre le pipeline sur son étape.
class _CarteDomaine extends StatelessWidget {
  const _CarteDomaine({
    required this.domaine,
    required this.repartition,
    required this.peutDetail,
    required this.surDetail,
  });

  final DomaineCapacite domaine;
  final Map<pipeline.EtapePipeline, int>? repartition;
  final bool peutDetail;
  final VoidCallback surDetail;

  @override
  Widget build(BuildContext context) {
    final accent = couleurDomaine(domaine.couleur);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8EAED)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [accent.withValues(alpha: 0.12), Colors.white, accent.withValues(alpha: 0.08)],
            stops: const [0, 0.45, 1],
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: peutDetail ? surDetail : null,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _IconeDomaine(domaine: domaine),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                domaine.nom,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                              ),
                              if (domaine.sousTitre.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  domaine.sousTitre.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: accent,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        domaine.estEngage
                            ? _pastilleActive('Engagé')
                            : _pastilleNeutre('Non engagé'),
                      ],
                    ),
                    if (peutDetail) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton(
                          onPressed: surDetail,
                          style: FilledButton.styleFrom(
                            backgroundColor: CouleursCnx.primaire,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: const Text("S'engager"),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ClipRRect(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(15)),
                child: Container(
                  color: const Color(0xFFEEF0F2),
                  child: Row(
                    children: [
                      for (final (index, etape) in pipeline.EtapePipeline.values.indexed) ...[
                        if (index > 0) const SizedBox(width: 1),
                        Expanded(
                          child: InkWell(
                            onTap: () => context.go(Routes.versPipeline(etape: etape.name)),
                            child: Container(
                              color: const Color(0xFFFAFBFB),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      switch (etape) {
                                        pipeline.EtapePipeline.opportunite => 'OPPORTUNITÉS',
                                        pipeline.EtapePipeline.offre => 'OFFRES',
                                        pipeline.EtapePipeline.projet => 'PROJETS',
                                      },
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.8,
                                        color: _grisTitre,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    repartition == null ? '…' : '${repartition![etape]}',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: accent,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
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

// Détail d'un domaine : description, chiffres, offres et plateformes associées.
class _DetailDomaine extends ConsumerWidget {
  const _DetailDomaine({required this.idDomaine});

  final int idDomaine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogue = ref.watch(catalogueCapacitesProvider).value;
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final domaine = catalogue?.domaines.where((d) => d.id == idDomaine).firstOrNull;
    if (catalogue == null || domaine == null || utilisateur == null) {
      return const SizedBox(height: 200, child: AffichageChargement(forme: FormeSquelette.cartes));
    }
    final peutEngager = utilisateur.peut('client.home.domains.engage');
    final accent = couleurDomaine(domaine.couleur);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, defilement) => Column(
        children: [
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: domaine.estEngage ? _vert : const Color(0xFFE2E5E9),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            ),
          ),
          Expanded(
            child: ListView(
              controller: defilement,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'DOMAINE DE CAPACITÉS',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                              color: _grisTitre,
                            ),
                          ),
                          domaine.estEngage
                              ? _pastilleActive('Engagé')
                              : _pastilleNeutre('Non engagé'),
                          if (!domaine.estEngage && peutEngager)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FilledButton(
                                  onPressed: () =>
                                      demander(context, ref, demandeEngagement(domaine)),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: CouleursCnx.primaire,
                                    visualDensity: VisualDensity.compact,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: const Text("S'engager ?"),
                                ),
                                IconButton(
                                  tooltip: "Plus d'informations",
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _expliquerEngagement(context),
                                  icon: const Icon(
                                    Icons.info_outline_rounded,
                                    size: 18,
                                    color: _grisTitre,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fermer',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _IconeDomaine(domaine: domaine, taille: 52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            domaine.nom,
                            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                          ),
                          if (domaine.sousTitre.isNotEmpty)
                            Text(
                              domaine.sousTitre.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: accent,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (domaine.description.isNotEmpty) ...[
                  Text(
                    domaine.description,
                    style: const TextStyle(fontSize: 14.5, height: 1.6, color: Color(0xFF354155)),
                  ),
                  const SizedBox(height: 18),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Chiffre(
                      libelle: 'PROJETS',
                      valeur: domaine.nombreProjets == 0 ? '—' : '${domaine.nombreProjets}',
                    ),
                    const SizedBox(width: 8),
                    _Chiffre(
                      libelle: 'SUPPORT',
                      valeur: domaine.nombreRequetes == 0 ? '—' : '${domaine.nombreRequetes}',
                    ),
                    const SizedBox(width: 8),
                    _Chiffre(
                      libelle: 'RÉFÉRENT',
                      valeur: domaine.nomReferent.isEmpty ? 'Non désigné' : domaine.nomReferent,
                      petit: true,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _OffresDomaine(
                  domaine: domaine,
                  idsOffresEnCours: catalogue.idsOffresEnCours,
                  utilisateur: utilisateur,
                ),
                const SizedBox(height: 20),
                const Text('PLATEFORMES ASSOCIÉES', style: _styleTitreSection),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final id in domaine.idsPlateformes)
                      if (catalogue.plateformes.where((p) => p.id == id).firstOrNull
                          case final plateforme?)
                        _pastilleActive(plateforme.nom),
                  ],
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: const BoxDecoration(
                color: Color(0xFFFAFBFB),
                border: Border(top: BorderSide(color: Color(0xFFEEF0F2))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        context.go(Routes.pipeline);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: CouleursCnx.texte,
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Projets liés', textAlign: TextAlign.center),
                    ),
                  ),
                  if (peutEngager) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: () => demander(context, ref, demandeSupport(domaine)),
                        style: FilledButton.styleFrom(
                          backgroundColor: CouleursCnx.primaire,
                          minimumSize: const Size.fromHeight(44),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Demande de support', textAlign: TextAlign.center),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _expliquerEngagement(BuildContext context) => showDialog<void>(
    context: context,
    builder: (contexte) => AlertDialog(
      icon: const Icon(Icons.info_outline_rounded, color: _vert),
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

class _Chiffre extends StatelessWidget {
  const _Chiffre({required this.libelle, required this.valeur, this.petit = false});

  final String libelle;
  final String valeur;
  final bool petit;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      constraints: const BoxConstraints(minHeight: 66),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFBFB),
        border: Border.all(color: const Color(0xFFEEF0F2)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            libelle,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: Color(0xFFB7C0CB),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            valeur,
            style: TextStyle(
              fontSize: petit ? 13 : 19,
              fontWeight: petit ? FontWeight.w600 : FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

// Offres d'un domaine : celles déjà demandées (« Vos offres en cours », avec le
// suivi de la demande puis de l'élément du pipeline qui en est né), puis les autres.
class _OffresDomaine extends ConsumerWidget {
  const _OffresDomaine({
    required this.domaine,
    required this.idsOffresEnCours,
    required this.utilisateur,
  });

  final DomaineCapacite domaine;
  final Set<int> idsOffresEnCours;
  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requetes = ref.watch(requetesProvider).value ?? const <RequeteSupport>[];
    final affaires = ref.watch(affairesProvider).value ?? const <AffairePipeline>[];
    if (domaine.offres.isEmpty) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('OFFRES DU DOMAINE', style: _styleTitreSection),
          SizedBox(height: 8),
          Text(
            'Aucune offre publiée pour ce domaine pour le moment.',
            style: TextStyle(fontSize: 13, color: _grisTitre),
          ),
        ],
      );
    }
    final enCours = domaine.offres
        .where((o) => idsOffresEnCours.contains(o.id) || requetes.any((r) => r.idOffre == o.id))
        .toList();
    final autres = domaine.offres.where((o) => !enCours.contains(o)).toList();
    final peutDemander = utilisateur.peut('client.home.domains.request-offer');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (enCours.isNotEmpty) ...[
          const Text('VOS OFFRES EN COURS', style: _styleTitreSection),
          const SizedBox(height: 4),
          for (final offre in enCours)
            _LigneOffreEnCours(
              offre: offre,
              suivi: suiviOffre(offre, requetes, affaires),
              utilisateur: utilisateur,
            ),
          const SizedBox(height: 16),
        ],
        if (autres.isNotEmpty) ...[
          Text(
            enCours.isEmpty ? 'OFFRES DU DOMAINE' : 'AUTRES OFFRES DU DOMAINE',
            style: _styleTitreSection,
          ),
          const SizedBox(height: 4),
          for (final offre in autres)
            _LigneOffre(
              offre: offre,
              actions: [
                offre.disponible ? _pastilleActive('Disponible') : _pastilleNeutre('Indisponible'),
                if (peutDemander)
                  OutlinedButton(
                    onPressed: () => demander(context, ref, demandeOffre(domaine, offre)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CouleursCnx.texte,
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                    ),
                    child: const Text('Faire une demande', style: TextStyle(fontSize: 12.5)),
                  ),
              ],
            ),
        ],
      ],
    );
  }
}

// Ligne d'une offre : son nom (avec sa description au toucher du « i »), et ses actions dessous à droite.
class _LigneOffre extends StatelessWidget {
  const _LigneOffre({required this.offre, required this.actions, this.enGras = false});

  final OffreCapacite offre;
  final List<Widget> actions;
  final bool enGras;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEEF0F2))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  offre.libelle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: enGras ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              if (offre.description.isNotEmpty)
                IconButton(
                  tooltip: "À propos de l'offre",
                  visualDensity: VisualDensity.compact,
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (contexte) => AlertDialog(
                      title: Text(
                        offre.libelle,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      content: Text(
                        offre.description,
                        style: const TextStyle(fontSize: 13.5, height: 1.5),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(contexte).pop(),
                          child: const Text('Fermer'),
                        ),
                      ],
                    ),
                  ),
                  icon: const Icon(Icons.info_outline_rounded, size: 17, color: _grisTitre),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: actions,
          ),
        ],
      ),
    );
  }
}

class _LigneOffreEnCours extends ConsumerWidget {
  const _LigneOffreEnCours({required this.offre, required this.suivi, required this.utilisateur});

  final OffreCapacite offre;
  final ({List<RequeteSupport> demandes, List<AffairePipeline> elements}) suivi;
  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final petit = OutlinedButton.styleFrom(
      foregroundColor: CouleursCnx.texte,
      visualDensity: VisualDensity.compact,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
    );
    if (suivi.elements.isEmpty) {
      final derniere = suivi.demandes.firstOrNull;
      return _LigneOffre(
        offre: offre,
        enGras: true,
        actions: [
          _pastilleAlerte(derniere == null ? 'Envoyée' : support.libelleStatut(derniere.statut)),
          OutlinedButton(
            onPressed: () =>
                context.push(Routes.versRequetes(onglet: support.OngletRequetes.soumises.name)),
            style: petit,
            child: const Text('Voir la demande', style: TextStyle(fontSize: 12.5)),
          ),
        ],
      );
    }
    return _LigneOffre(
      offre: offre,
      enGras: true,
      actions: [
        for (final affaire in suivi.elements) ...[
          _pastilleEtape(affaire),
          if (pipeline.etapeDe(affaire) == pipeline.EtapePipeline.offre)
            affaire.offreValideeLe == null
                ? _pastilleNeutre('En attente de validation')
                : _pastilleActive('Offre validée'),
          if (pipeline.etapeDe(affaire) == pipeline.EtapePipeline.offre &&
              affaire.offreValideeLe == null &&
              utilisateur.peut('client.home.domains.validate-offer') &&
              affaire.idClientPrincipal == utilisateur.id)
            FilledButton(
              onPressed: () => _validerOffre(context, ref, affaire),
              style: FilledButton.styleFrom(
                backgroundColor: CouleursCnx.primaire,
                visualDensity: VisualDensity.compact,
              ),
              child: const Text("Valider l'offre", style: TextStyle(fontSize: 12.5)),
            ),
          if (utilisateur.peut(pipeline.etapeDe(affaire).privilege))
            OutlinedButton(
              onPressed: () => context.push(Routes.versFicheProjet(affaire.id)),
              style: petit,
              child: Text(switch (pipeline.etapeDe(affaire)) {
                pipeline.EtapePipeline.opportunite => "Voir l'opportunité",
                pipeline.EtapePipeline.offre => "Voir l'offre",
                pipeline.EtapePipeline.projet => 'Voir le projet',
              }, style: const TextStyle(fontSize: 12.5)),
            ),
        ],
      ],
    );
  }

  // « Étape · statut », l'étape seule quand le statut porte le même nom.
  Widget _pastilleEtape(AffairePipeline affaire) {
    final etape = pipeline.etapeDe(affaire);
    final statut = pipeline.libelleStatut(affaire.statut);
    final libelle = etape.libelle.toLowerCase() == statut.trim().toLowerCase()
        ? etape.libelle
        : '${etape.libelle} · $statut';
    return etape == pipeline.EtapePipeline.projet
        ? _pastilleActive(libelle)
        : _pastilleAlerte(libelle);
  }

  // Même confirmation que la fiche du pipeline.
  Future<void> _validerOffre(BuildContext context, WidgetRef ref, AffairePipeline affaire) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (contexte) => AlertDialog(
        title: const Text("Valider l'offre"),
        content: Text(
          "Confirmez-vous la validation de l'offre « ${affaire.nom} » ? Elle passera alors au statut suivant.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexte).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(contexte).pop(true),
            child: const Text('Valider'),
          ),
        ],
      ),
    );
    if (confirme != true) return;
    final resultat = await ref.read(depotPipelineProvider).validerOffre(affaire.id);
    if (!context.mounted) return;
    switch (resultat) {
      case Succes():
        afficherMessage(context, 'Offre validée.');
        ref.invalidate(affairesProvider);
        ref.invalidate(catalogueCapacitesProvider);
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }
}

// ——— Plateformes digitales ———

class _ListePlateformes extends ConsumerWidget {
  const _ListePlateformes({required this.catalogue, required this.utilisateur});

  final CatalogueCapacites catalogue;
  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final acces = ref.watch(mesAccesPlateformesProvider).value ?? const {};
    final cnxOneActif = ref.watch(etatCnxOneProvider).value?.actif ?? false;
    final statuts = {
      for (final p in catalogue.plateformes)
        p.id: statutPlateforme(p, acces: acces, cnxOneActif: cnxOneActif),
    };
    final actives = statuts.values.where((s) => s == StatutPlateforme.actif).length;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      children: [
        const Text('PLATEFORMES DIGITALES', style: _styleSurtitre),
        const SizedBox(height: 4),
        Text(
          '$actives accès actif${actives > 1 ? 's' : ''} · ${catalogue.plateformes.length - actives} à activer',
          style: const TextStyle(fontSize: 12.5, color: _grisTitre),
        ),
        const SizedBox(height: 14),
        if (catalogue.plateformes.isEmpty)
          const AffichageVide(
            titre: 'Aucune plateforme',
            texte: "Aucune plateforme n'est publiée pour le moment.",
          ),
        for (final plateforme in catalogue.plateformes) ...[
          _CartePlateforme(
            plateforme: plateforme,
            statut: statuts[plateforme.id]!,
            surDetail: utilisateur.peut('client.home.platforms.detail')
                ? () => _ouvrirPlateforme(context, plateforme, statuts[plateforme.id]!)
                : null,
            action: _ActionPlateforme(
              plateforme: plateforme,
              statut: statuts[plateforme.id]!,
              utilisateur: utilisateur,
            ),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  void _ouvrirPlateforme(BuildContext context, PlateformeCnx plateforme, StatutPlateforme statut) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        builder: (_) => _DetailPlateforme(
          plateforme: plateforme,
          statut: statut,
          action: _ActionPlateforme(
            plateforme: plateforme,
            statut: statut,
            utilisateur: utilisateur,
            pleineLargeur: true,
          ),
        ),
      );
}

class _CartePlateforme extends StatelessWidget {
  const _CartePlateforme({
    required this.plateforme,
    required this.statut,
    required this.surDetail,
    required this.action,
  });

  final PlateformeCnx plateforme;
  final StatutPlateforme statut;
  final VoidCallback? surDetail;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final sombre = plateforme.estSombre;
    return Material(
      color: sombre ? const Color(0xFF111928) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: sombre ? const Color(0xFF111928) : const Color(0xFFE8EAED)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: surDetail,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plateforme.nom,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: sombre ? Colors.white : CouleursCnx.texte,
                          ),
                        ),
                        if (plateforme.accroche.isNotEmpty)
                          Text(
                            plateforme.accroche,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: sombre ? _grisTitre : const Color(0xFF6B7280),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  statut == StatutPlateforme.actif
                      ? _pastilleActive(statut.libelle)
                      : _pastilleAlerte(statut.libelle),
                ],
              ),
              if (plateforme.etiquettes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final e in plateforme.etiquettes) _Etiquette(e, sombre: sombre)],
                ),
              ],
              const SizedBox(height: 14),
              Align(alignment: Alignment.centerRight, child: action),
            ],
          ),
        ),
      ),
    );
  }
}

class _Etiquette extends StatelessWidget {
  const _Etiquette(this.texte, {this.sombre = false});

  final String texte;
  final bool sombre;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: sombre ? Colors.white24 : const Color(0xFFE2E5E9), width: 1.5),
    ),
    child: Text(
      texte,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: sombre ? const Color(0xFFB4B4B4) : const Color(0xFF354155),
      ),
    ),
  );
}

class _DetailPlateforme extends StatelessWidget {
  const _DetailPlateforme({required this.plateforme, required this.statut, required this.action});

  final PlateformeCnx plateforme;
  final StatutPlateforme statut;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final actif = statut == StatutPlateforme.actif;
    final description = texteSansHtml(plateforme.description);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, defilement) => Column(
        children: [
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: actif ? _vert : const Color(0xFFE2E5E9),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            ),
          ),
          Expanded(
            child: ListView(
              controller: defilement,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              children: [
                Row(
                  children: [
                    const Text(
                      'PLATEFORME DIGITALE',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: _grisTitre,
                      ),
                    ),
                    const SizedBox(width: 10),
                    actif ? _pastilleActive(statut.libelle) : _pastilleAlerte(statut.libelle),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Fermer',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  plateforme.nom,
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                if (plateforme.accroche.isNotEmpty) ...[
                  Text(
                    ajouterAbreviation(plateforme.accroche, plateforme.abreviation),
                    style: const TextStyle(fontSize: 14.5, height: 1.6, color: Color(0xFF354155)),
                  ),
                  const SizedBox(height: 14),
                ],
                if (description.isNotEmpty) ...[
                  Text(
                    description,
                    style: const TextStyle(fontSize: 14, height: 1.6, color: Color(0xFF354155)),
                  ),
                  const SizedBox(height: 18),
                ],
                if (plateforme.etiquettes.isNotEmpty) ...[
                  const Text('CARACTÉRISTIQUES', style: _styleTitreSection),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final e in plateforme.etiquettes) _Etiquette(e)],
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: const BoxDecoration(
                color: Color(0xFFFAFBFB),
                border: Border(top: BorderSide(color: Color(0xFFEEF0F2))),
              ),
              child: action,
            ),
          ),
        ],
      ),
    );
  }
}

// Action d'une plateforme : ouvrir CNX ONE, accès déjà actif, ou demande d'accès pré-remplie.
class _ActionPlateforme extends ConsumerStatefulWidget {
  const _ActionPlateforme({
    required this.plateforme,
    required this.statut,
    required this.utilisateur,
    this.pleineLargeur = false,
  });

  final PlateformeCnx plateforme;
  final StatutPlateforme statut;
  final Utilisateur utilisateur;
  final bool pleineLargeur;

  @override
  ConsumerState<_ActionPlateforme> createState() => _ActionPlateformeState();
}

class _ActionPlateformeState extends ConsumerState<_ActionPlateforme> {
  bool _ouverture = false;

  // Avec plusieurs entreprises, le compte choisit celle à ouvrir dans CNX ONE.
  Future<void> _ouvrirCnxOne() async {
    if (Environnement.urlRetourCnxOne.isEmpty) {
      afficherMessage(
        context,
        "L'ouverture de CNX ONE n'est pas encore configurée sur l'application.",
        erreur: true,
      );
      return;
    }
    final etat = await ref.read(etatCnxOneProvider.future);
    if (!mounted) return;
    int? idEntreprise = etat.entreprises.firstOrNull?.id;
    if (etat.entreprises.length > 1) {
      idEntreprise = await showModalBottomSheet<int>(
        context: context,
        showDragHandle: true,
        builder: (contexte) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  'Ouvrir CNX ONE pour…',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              for (final e in etat.entreprises)
                ListTile(
                  leading: const Icon(Icons.business_rounded),
                  title: Text(e.nom.isEmpty ? 'Entreprise ${e.id}' : e.nom),
                  onTap: () => Navigator.of(contexte).pop(e.id),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
      if (idEntreprise == null) return;
    }
    setState(() => _ouverture = true);
    final resultat = await ref
        .read(depotMesDemandesProvider)
        .autorisationCnxOne(idEntreprise: idEntreprise);
    if (!mounted) return;
    setState(() => _ouverture = false);
    switch (resultat) {
      case Succes(:final donnee):
        await ouvrirPageWeb(donnee);
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.plateforme;
    final (libelle, action) = switch (widget.statut) {
      StatutPlateforme.actif when p.aUnAccesNatif => (
        _ouverture ? 'Ouverture…' : 'Ouvrir',
        _ouverture ? null : _ouvrirCnxOne,
      ),
      StatutPlateforme.actif => ('Accès actif', null),
      _ => (
        "Demander l'accès",
        widget.utilisateur.peut('client.home.platforms.request-access')
            ? () => demander(context, ref, demandeAcces(p))
            : null,
      ),
    };
    return FilledButton(
      onPressed: action,
      style: FilledButton.styleFrom(
        backgroundColor: CouleursCnx.primaire,
        disabledBackgroundColor: const Color(0xFFE5E7EB),
        minimumSize: widget.pleineLargeur ? const Size.fromHeight(46) : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(libelle),
    );
  }
}
