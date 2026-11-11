import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../composants/defilement.dart';
import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fichiers/gestion_fichiers.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_cnx_brand.dart';
import 'modeles_cnx_brand.dart';

// CNX Brand côté client, comme la vitrine du site web : les documents mis en
// avant (le premier en plus grand, « Nouveau » tant qu'il n'a pas été ouvert),
// puis la bibliothèque complète avec recherche et catégories. Un appui ouvre
// l'aperçu du document, d'où on l'ouvre avec l'application du téléphone.
class EcranCnxBrand extends ConsumerStatefulWidget {
  const EcranCnxBrand({super.key});

  @override
  ConsumerState<EcranCnxBrand> createState() => _EcranCnxBrandState();
}

class _EcranCnxBrandState extends ConsumerState<EcranCnxBrand> {
  final _recherche = TextEditingController();
  Timer? _attente;
  int? _idCategorie;

  final _documents = <DocumentBrand>[];
  int _page = 0;
  int _derniere = 1;
  int _total = 0;
  bool _chargement = true;
  bool _chargementSuite = false;
  String? _erreur;

  // Une réponse arrivée après un changement de filtre est ignorée.
  int _generation = 0;

  bool get _filtreActif => _recherche.text.trim().isNotEmpty || _idCategorie != null;

  @override
  void initState() {
    super.initState();
    _charger(depuisDebut: true);
  }

  @override
  void dispose() {
    _attente?.cancel();
    _recherche.dispose();
    super.dispose();
  }

  // Changer un filtre repart de la première page, comme sur le site web.
  Future<void> _charger({required bool depuisDebut}) async {
    final generation = depuisDebut ? ++_generation : _generation;
    final page = depuisDebut ? 1 : _page + 1;
    setState(() {
      if (depuisDebut) {
        _chargement = true;
        _erreur = null;
      } else {
        _chargementSuite = true;
      }
    });
    final resultat = await ref
        .read(depotCnxBrandProvider)
        .documents(recherche: _recherche.text, idCategorie: _idCategorie, page: page);
    if (!mounted || generation != _generation) return;
    setState(() {
      _chargement = false;
      _chargementSuite = false;
      switch (resultat) {
        case Succes(:final donnee):
          if (depuisDebut) _documents.clear();
          _documents.addAll(donnee.documents);
          _page = page;
          _derniere = donnee.derniere;
          _total = donnee.total;
        case Echec(:final erreur):
          if (depuisDebut) {
            _erreur = erreur.message;
          } else {
            afficherMessage(context, erreur.message, erreur: true);
          }
      }
    });
  }

  void _surSaisie(String _) {
    _attente?.cancel();
    _attente = Timer(const Duration(milliseconds: 400), () => _charger(depuisDebut: true));
    setState(() {});
  }

  void _choisirCategorie(int? id) {
    if (id == _idCategorie) return;
    _idCategorie = id;
    _charger(depuisDebut: true);
  }

  Future<void> _actualiser() async {
    ref.invalidate(misEnAvantBrandProvider);
    ref.invalidate(categoriesBrandProvider);
    await _charger(depuisDebut: true);
  }

  void _apercu(DocumentBrand document) {
    ref.read(documentsBrandVusProvider.notifier).marquerVu(document.id);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: CouleursCnx.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => _FeuilleApercu(document: document),
    );
  }

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;

    return Scaffold(
      backgroundColor: CouleursCnx.fondEcran,
      body: Column(
        children: [
          const Entete(titre: 'CNX Brand', avecRetour: true),
          Expanded(
            child: utilisateur == null
                ? const AffichageChargement()
                : !utilisateur.peut('client.brand')
                    ? const AffichageVide(
                        icone: Icons.palette_outlined,
                        titre: 'CNX Brand non disponible',
                        texte: 'Votre rôle ne donne pas accès aux documents de la marque.',
                      )
                    : RefreshIndicator(
                        color: CouleursCnx.primaire,
                        onRefresh: _actualiser,
                        child: _contenu(),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _contenu() {
    final enAvant = ref.watch(misEnAvantBrandProvider).value ?? const <DocumentBrand>[];
    final vus = ref.watch(documentsBrandVusProvider).value ?? const <int>{};
    final categories = ref.watch(categoriesBrandProvider).value ?? const <CategorieBrand>[];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      children: [
        const Text(
          'Flyers, brochures et visuels officiels CNX, prêts à télécharger.',
          style: TextStyle(color: CouleursCnx.texteSecondaire, fontSize: 13.5),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _recherche,
          onChanged: _surSaisie,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Rechercher un document',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _recherche.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Effacer',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _recherche.clear();
                      _surSaisie('');
                    },
                  ),
          ),
        ),
        if (enAvant.isNotEmpty) ...[
          const SizedBox(height: 20),
          const _TitreSection('Mis en avant'),
          const SizedBox(height: 10),
          SizedBox(
            height: 214,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: enAvant.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, rang) {
                final document = enAvant[rang];
                return SizedBox(
                  // Le premier document est le plus grand, comme la vitrine du site.
                  width: rang == 0 ? 290 : 220,
                  child: _CarteVitrine(
                    document: document,
                    estNouveau: !vus.contains(document.id),
                    surAppui: () => _apercu(document),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 22),
        _TitreSection(_chargement ? 'Tous les documents' : 'Tous les documents ($_total)'),
        if (categories.isNotEmpty) ...[
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _PastilleCategorie(libelle: 'Toutes', actif: _idCategorie == null, surAppui: () => _choisirCategorie(null)),
                for (final categorie in categories) ...[
                  const SizedBox(width: 8),
                  _PastilleCategorie(
                    libelle: categorie.nom,
                    actif: _idCategorie == categorie.id,
                    surAppui: () => _choisirCategorie(categorie.id),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        ..._bibliotheque(),
      ],
    );
  }

  List<Widget> _bibliotheque() {
    if (_chargement) {
      return const [Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator()))];
    }
    final erreur = _erreur;
    if (erreur != null) {
      return [SizedBox(height: 260, child: AffichageErreur(message: erreur, surReessai: () => _charger(depuisDebut: true)))];
    }
    if (_documents.isEmpty) {
      return [
        SizedBox(
          height: 240,
          child: AffichageVide(
            icone: Icons.image_search_rounded,
            titre: 'Aucun document',
            texte: _filtreActif ? 'Aucun document ne correspond à ces critères.' : "Aucun document disponible pour l'instant.",
          ),
        ),
      ];
    }
    return [
      // Deux cartes par ligne, de même hauteur.
      for (var i = 0; i < _documents.length; i += 2)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _CarteDocument(document: _documents[i], surAppui: () => _apercu(_documents[i]))),
                const SizedBox(width: 12),
                Expanded(
                  child: i + 1 < _documents.length
                      ? _CarteDocument(document: _documents[i + 1], surAppui: () => _apercu(_documents[i + 1]))
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      if (_page < _derniere)
        Center(
          child: _chargementSuite
              ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())
              : TextButton.icon(
                  onPressed: () => _charger(depuisDebut: false),
                  icon: const Icon(Icons.expand_more_rounded),
                  label: const Text('Charger plus'),
                ),
        ),
    ];
  }
}

class _TitreSection extends StatelessWidget {
  const _TitreSection(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) =>
      Text(texte, style: const TextStyle(color: CouleursCnx.texte, fontSize: 15, fontWeight: FontWeight.w700));
}

class _PastilleCategorie extends StatelessWidget {
  const _PastilleCategorie({required this.libelle, required this.actif, required this.surAppui});

  final String libelle;
  final bool actif;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return ElementDefilant(
      constructeur: (reveler) => Material(
        color: actif ? CouleursCnx.primaire : CouleursCnx.surface,
        shape: StadiumBorder(side: BorderSide(color: actif ? CouleursCnx.primaire : CouleursCnx.bordure)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            reveler();
            surAppui();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              libelle,
              style: TextStyle(
                color: actif ? Colors.white : CouleursCnx.texteCorps,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Vignette d'un document : miniature ou image, sinon l'icône de son type.
// Une vidéo porte un bouton lecture ; « Nouveau » et « En avant » en haut à gauche.
class _Vignette extends StatelessWidget {
  const _Vignette({required this.document, this.estNouveau = false});

  final DocumentBrand document;
  final bool estNouveau;

  @override
  Widget build(BuildContext context) {
    final adresse = document.vignette;
    final icone = Center(
      child: Icon(
        document.nature == NatureBrand.video
            ? Icons.movie_outlined
            : document.estPdf
                ? Icons.picture_as_pdf_outlined
                : Icons.insert_drive_file_outlined,
        size: 38,
        color: document.estPdf ? const Color(0xFFD14343) : const Color(0xFF8D97A5),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFFF2F4F6)),
        if (adresse == null)
          icone
        else
          Image.network(
            adresse,
            // Une image de marque est montrée entière ; une miniature remplit la carte.
            fit: document.miniature != null || document.nature == NatureBrand.video ? BoxFit.cover : BoxFit.contain,
            errorBuilder: (_, _, _) => icone,
            loadingBuilder: (_, enfant, progression) =>
                progression == null ? enfant : const Center(child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))),
          ),
        if (document.nature == NatureBrand.video && adresse != null)
          Center(
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(color: Color(0x99111928), shape: BoxShape.circle),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 24),
            ),
          ),
        if (estNouveau || document.enAvant)
          Positioned(
            top: 8,
            left: 8,
            child: Wrap(
              spacing: 6,
              children: [
                if (estNouveau) const _Badge(libelle: 'Nouveau', fond: CouleursCnx.primaire, texte: Colors.white),
                if (document.enAvant) const _Badge(libelle: 'En avant', fond: Color(0xFFFFF4E0), texte: CouleursCnx.ambre, icone: Icons.star_rounded),
              ],
            ),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.libelle, required this.fond, required this.texte, this.icone});

  final String libelle;
  final Color fond;
  final Color texte;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[Icon(icone, size: 11, color: texte), const SizedBox(width: 3)],
          Text(libelle, style: TextStyle(color: texte, fontSize: 10.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

// Carte de la vitrine « Mis en avant » : grande vignette, nom et catégorie.
class _CarteVitrine extends StatelessWidget {
  const _CarteVitrine({required this.document, required this.estNouveau, required this.surAppui});

  final DocumentBrand document;
  final bool estNouveau;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CouleursCnx.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: CouleursCnx.bordure)),
      child: InkWell(
        onTap: surAppui,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _Vignette(document: document, estNouveau: estNouveau)),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.nom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: CouleursCnx.texte, fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [?document.categorie?.nom, tailleBrand(document.taille)].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: CouleursCnx.texteSecondaire, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Carte de la bibliothèque : vignette carrée, nom, catégorie, poids et auteur.
class _CarteDocument extends StatelessWidget {
  const _CarteDocument({required this.document, required this.surAppui});

  final DocumentBrand document;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CouleursCnx.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: CouleursCnx.bordure)),
      child: InkWell(
        onTap: surAppui,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(aspectRatio: 1, child: _Vignette(document: document)),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.nom,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: CouleursCnx.texte, fontSize: 13, fontWeight: FontWeight.w700, height: 1.25),
                  ),
                  if (document.categorie != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      document.categorie!.nom,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: CouleursCnx.primaire, fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    [tailleBrand(document.taille), ?document.auteur].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFF8D97A5), fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Aperçu d'un document : grande vignette, description complète, puis ouverture
// du fichier avec l'application du téléphone (lecteur PDF, galerie, lecteur vidéo).
class _FeuilleApercu extends ConsumerStatefulWidget {
  const _FeuilleApercu({required this.document});

  final DocumentBrand document;

  @override
  ConsumerState<_FeuilleApercu> createState() => _FeuilleApercuState();
}

class _FeuilleApercuState extends ConsumerState<_FeuilleApercu> {
  bool _ouverture = false;

  Future<void> _ouvrir() async {
    final document = widget.document;
    // Une vidéo est hébergée à part : elle se lit directement, sans tout télécharger.
    final adresse = document.adresse;
    if (document.nature == NatureBrand.video && adresse != null) {
      final lancee = await launchUrl(Uri.parse(adresse), mode: LaunchMode.externalApplication);
      if (!lancee && mounted) afficherMessage(context, "Impossible d'ouvrir cette vidéo.", erreur: true);
      return;
    }
    setState(() => _ouverture = true);
    final resultat = await ref.read(gestionFichiersProvider).ouvrir(
      adresses: ['/cnx-brand-assets/${document.id}/download', ?adresse],
      nom: document.nomFichier,
    );
    if (!mounted) return;
    setState(() => _ouverture = false);
    if (resultat case Echec(:final erreur)) afficherMessage(context, erreur.message, erreur: true);
  }

  @override
  Widget build(BuildContext context) {
    final document = widget.document;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (_, defilement) => Column(
        children: [
          const SizedBox(height: 10),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: CouleursCnx.bordure, borderRadius: BorderRadius.circular(2))),
          Expanded(
            child: ListView(
              controller: defilement,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(aspectRatio: 1.4, child: _Vignette(document: document)),
                ),
                const SizedBox(height: 16),
                Text(document.nom, style: const TextStyle(color: CouleursCnx.texte, fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (document.categorie != null)
                      _Badge(libelle: document.categorie!.nom, fond: CouleursCnx.primaireClair, texte: CouleursCnx.primaire),
                    if (document.extension.isNotEmpty)
                      _Badge(libelle: document.extension.toUpperCase(), fond: CouleursCnx.fondBoutonRond, texte: CouleursCnx.texteCorps),
                    Text(
                      [tailleBrand(document.taille), ?document.auteur].join(' · '),
                      style: const TextStyle(color: CouleursCnx.texteSecondaire, fontSize: 12.5),
                    ),
                  ],
                ),
                if (document.description != null) ...[
                  const SizedBox(height: 14),
                  Text(document.description!, style: const TextStyle(color: CouleursCnx.texteCorps, fontSize: 14, height: 1.45)),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: CouleursCnx.primaire,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _ouverture ? null : _ouvrir,
                  icon: _ouverture
                      ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Icon(document.nature == NatureBrand.video ? Icons.play_circle_outline_rounded : Icons.open_in_new_rounded),
                  label: Text(document.nature == NatureBrand.video ? 'Lire la vidéo' : 'Ouvrir le document'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
