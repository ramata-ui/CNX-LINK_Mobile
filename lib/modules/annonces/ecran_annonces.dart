import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/defilement.dart';
import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../visite_guidee/cible_visite.dart';
import 'carte_annonce.dart';
import 'depot_annonces.dart';
import 'modeles_annonces.dart';
import 'regles_annonces.dart';

// Fil des annonces, comme le site web côté client : filtres Ancienneté, Type et
// Période, puis les cartes de la plus récente à la plus ancienne. Ouvert depuis
// la carte « Annonces publiées » du tableau de bord, il montre le mois en cours.
class EcranAnnonces extends ConsumerStatefulWidget {
  const EcranAnnonces({super.key, this.moisEnCoursSeulement = false});

  final bool moisEnCoursSeulement;

  @override
  ConsumerState<EcranAnnonces> createState() => _EcranAnnoncesState();
}

class _EcranAnnoncesState extends ConsumerState<EcranAnnonces> {
  static const _tous = '';

  String _anciennete = _tous;
  TypeAnnonce? _type;
  late DateTimeRange? _periode = widget.moisEnCoursSeulement ? moisEnCours(DateTime.now()) : null;

  bool get _filtreActif => _anciennete != _tous || _type != null || _periode != null;

  void _reinitialiser() => setState(() {
    _anciennete = _tous;
    _type = null;
    _periode = null;
  });

  Future<void> _choisirPeriode() async {
    final maintenant = DateTime.now();
    final choix = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(maintenant.year + 1, 12, 31),
      initialDateRange: _periode,
      helpText: 'Période',
      saveText: 'Valider',
    );
    if (choix != null) setState(() => _periode = choix);
  }

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final droits = utilisateur == null ? null : DroitsAnnonces.de(utilisateur);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      body: Column(
        children: [
          const Entete(titre: 'Annonces', avecRetour: true),
          Expanded(
            child: utilisateur == null
                ? const AffichageChargement(forme: FormeSquelette.cartes)
                : !droits!.voir
                ? const AffichageVide(
                    icone: Icons.campaign_outlined,
                    titre: 'Annonces non disponibles',
                    texte: 'Votre rôle ne donne pas accès au fil des annonces.',
                  )
                : AffichageAsynchrone(
                    formeChargement: FormeSquelette.cartes,
                    valeur: ref.watch(annoncesProvider),
                    surReessai: () => ref.invalidate(annoncesProvider),
                    contenu: (annonces) => _fil(annonces, utilisateur.id, droits),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _fil(List<Annonce> annonces, int idUtilisateur, DroitsAnnonces droits) {
    final anciennetes = {for (final a in annonces) ?a.anciennete}.toList();
    final periode = _periode;
    final visibles = trierParDate(annonces)
        .where(
          (a) =>
              (_anciennete == _tous || a.anciennete == _anciennete) &&
              (_type == null || a.type == _type) &&
              (periode == null || estDansPeriode(a, periode)),
        )
        .toList();

    return RefreshIndicator(
      color: CouleursCnx.primaire,
      onRefresh: () => ref.refresh(annoncesProvider.future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          CibleVisite(
            nom: 'filtres-annonces',
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (anciennetes.isNotEmpty) ...[
                    _Filtre(
                      titre: 'Ancienneté',
                      libelle: _anciennete == _tous ? 'Ancienneté' : _anciennete,
                      actif: _anciennete != _tous,
                      options: {
                        _tous: 'Toutes annonces (${annonces.length})',
                        for (final valeur in anciennetes)
                          valeur:
                              '$valeur (${annonces.where((a) => a.anciennete == valeur).length})',
                      },
                      valeur: _anciennete,
                      surChoix: (v) => setState(() => _anciennete = v),
                    ),
                    const SizedBox(width: 8),
                  ],
                  _Filtre(
                    titre: "Type d'annonce",
                    libelle: _type?.libelle ?? 'Type',
                    actif: _type != null,
                    options: {
                      _tous: 'Tous (${annonces.length})',
                      for (final type in TypeAnnonce.values)
                        type.name:
                            '${type.libelle} (${annonces.where((a) => a.type == type).length})',
                    },
                    valeur: _type?.name ?? _tous,
                    surChoix: (v) => setState(
                      () => _type = TypeAnnonce.values.where((t) => t.name == v).firstOrNull,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _Pilule(
                    icone: Icons.calendar_month_rounded,
                    libelle: periode == null
                        ? 'Période'
                        : '${FormatCnx.jourMois(periode.start)} – ${FormatCnx.jourMois(periode.end)}',
                    actif: periode != null,
                    surAppui: _choisirPeriode,
                  ),
                  if (_filtreActif) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Réinitialiser les filtres',
                      onPressed: _reinitialiser,
                      style: IconButton.styleFrom(
                        backgroundColor: CouleursCnx.surface,
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                        fixedSize: const Size(40, 40),
                      ),
                      icon: const Icon(
                        Icons.restart_alt_rounded,
                        size: 18,
                        color: CouleursCnx.texteSecondaire,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (visibles.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: AffichageVide(
                icone: Icons.campaign_outlined,
                titre: 'Aucune annonce ne correspond aux filtres',
                texte: "Modifiez l'ancienneté, le type ou la période.",
              ),
            )
          else
            ..._sections(visibles, idUtilisateur, droits),
        ],
      ),
    );
  }

  // « À la une » : la première annonce mise en avant, posée sur une pile si
  // d'autres le sont aussi ; puis toutes les autres, de la plus récente à la plus ancienne.
  List<Widget> _sections(List<Annonce> visibles, int idUtilisateur, DroitsAnnonces droits) {
    final enAvant = visibles.where((a) => a.miseEnAvant).toList();
    final une = enAvant.firstOrNull;
    final suite = [
      for (final a in visibles)
        if (a != une) a,
    ];
    Widget carte(Annonce annonce) => CibleVisite(
      nom: 'fil-annonces',
      child: CarteAnnonce(
        annonce: annonce,
        idUtilisateur: idUtilisateur,
        droits: droits,
        surOuverture: droits.ouvrir
            ? () => context.push(Routes.versDetailAnnonce(annonce.id))
            : null,
        surCommentaires: droits.ouvrir
            ? () => context.push(Routes.versDetailAnnonce(annonce.id, commentaires: true))
            : null,
      ),
    );
    return [
      if (une != null) ...[
        _TitreSection(titre: 'À la une', compte: '${visibles.length} annonces'),
        _Pile(epaisseur: enAvant.length > 1 ? 2 : 0, child: carte(une)),
        if (suite.isNotEmpty) const _TitreSection(titre: 'Toutes les annonces'),
      ] else
        _TitreSection(titre: 'Toutes les annonces', compte: '${visibles.length} annonces'),
      for (final annonce in suite)
        Padding(padding: const EdgeInsets.only(bottom: 14), child: carte(annonce)),
    ];
  }
}

class _TitreSection extends StatelessWidget {
  const _TitreSection({required this.titre, this.compte});

  final String titre;
  final String? compte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(titre, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          if (compte != null)
            Text(compte!, style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire)),
        ],
      ),
    );
  }
}

// Carte posée sur une pile de cartes plus étroites, comme un paquet.
class _Pile extends StatelessWidget {
  const _Pile({required this.epaisseur, required this.child});

  final int epaisseur;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 18, top: epaisseur * 10.0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = epaisseur; i > 0; i--)
            Positioned(
              left: 14.0 * i,
              right: 14.0 * i,
              top: -10.0 * i,
              height: 40,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: i == 1 ? 0.85 : 0.6),
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

// Pilule de filtre, comme « Toutes annonces » sur la maquette : ouvre la liste des choix en bas de l'écran.
class _Filtre extends StatelessWidget {
  const _Filtre({
    required this.titre,
    required this.libelle,
    required this.actif,
    required this.options,
    required this.valeur,
    required this.surChoix,
  });

  final String titre;
  final String libelle;
  final bool actif;
  final Map<String, String> options;
  final String valeur;
  final ValueChanged<String> surChoix;

  Future<void> _ouvrir(BuildContext context) async {
    final choix = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: CouleursCnx.surface,
      builder: (contexte) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(titre, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
            for (final option in options.entries)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                title: Text(
                  option.value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: option.key == valeur ? FontWeight.w700 : FontWeight.w500,
                    color: option.key == valeur ? CouleursCnx.primaire : CouleursCnx.texte,
                  ),
                ),
                trailing: option.key == valeur
                    ? const Icon(Icons.check_rounded, color: CouleursCnx.primaire)
                    : null,
                onTap: () => Navigator.pop(contexte, option.key),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choix != null) surChoix(choix);
  }

  @override
  Widget build(BuildContext context) => _Pilule(
    libelle: libelle,
    actif: actif,
    iconeFin: Icons.expand_more_rounded,
    surAppui: () => _ouvrir(context),
  );
}

class _Pilule extends StatelessWidget {
  const _Pilule({
    required this.libelle,
    required this.actif,
    required this.surAppui,
    this.icone,
    this.iconeFin,
  });

  final String libelle;
  final bool actif;
  final VoidCallback surAppui;
  final IconData? icone;
  final IconData? iconeFin;

  @override
  Widget build(BuildContext context) {
    // Comme la maquette : pilule blanche, noire quand un filtre est choisi.
    final couleur = actif ? Colors.white : CouleursCnx.texte;
    return Material(
      color: actif ? const Color(0xFF231F20) : CouleursCnx.surface,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          revelerElement(context);
          surAppui();
        },
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icone != null) ...[
                Icon(icone, size: 16, color: couleur),
                const SizedBox(width: 6),
              ],
              Text(
                libelle,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: couleur),
              ),
              if (iconeFin != null) ...[
                const SizedBox(width: 4),
                Icon(iconeFin, size: 18, color: couleur),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
