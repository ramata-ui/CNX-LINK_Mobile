import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/champ_recherche.dart';
import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/lecteur_video/lire_video.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../visite_guidee/cible_visite.dart';
import 'depot_cnx_brand.dart';
import 'modeles_cnx_brand.dart';
import 'widgets/barre_categories.dart';
import 'widgets/bibliotheque_brand.dart';
import 'widgets/feuille_apercu.dart';
import 'widgets/rangee_vitrine.dart';
import 'widgets/titre_section.dart';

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

  // La recherche part 400 ms après la dernière frappe.
  void _surSaisie(String _) {
    _attente?.cancel();
    _attente = Timer(const Duration(milliseconds: 400), () => _charger(depuisDebut: true));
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
    final adresse = document.adresse;
    if (document.nature == NatureBrand.video && adresse != null) {
      unawaited(lireVideo(context, url: adresse, titre: document.nom));
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: CouleursCnx.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => FeuilleApercu(document: document),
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
                ? const AffichageChargement(forme: FormeSquelette.cartes)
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
    // Maquette « 20 · CNX Brand » : recherche, catégories, « En avant » puis la
    // bibliothèque en grille de deux.
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      children: [
        CibleVisite(
          nom: 'cnx-brand-bibliotheque',
          child: ChampRecherche(
            controleur: _recherche,
            indication: 'Rechercher un document',
            surChangement: _surSaisie,
          ),
        ),
        if (categories.isNotEmpty) ...[
          const SizedBox(height: 12),
          BarreCategories(
            categories: categories,
            idChoisi: _idCategorie,
            surChoix: _choisirCategorie,
          ),
        ],
        if (enAvant.isNotEmpty) ...[
          const SizedBox(height: 18),
          const TitreSection('En avant'),
          const SizedBox(height: 10),
          CibleVisite(
            nom: 'cnx-brand-vitrine',
            child: RangeeVitrine(documents: enAvant, vus: vus, surAppui: _apercu),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            const Expanded(child: TitreSection('Bibliothèque')),
            if (!_chargement)
              Text(
                '$_total document${_total > 1 ? 's' : ''}',
                style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
              ),
          ],
        ),
        const SizedBox(height: 12),
        BibliothequeBrand(
          documents: _documents,
          chargement: _chargement,
          chargementSuite: _chargementSuite,
          resteDesPages: _page < _derniere,
          filtreActif: _filtreActif,
          erreur: _erreur,
          surAppui: _apercu,
          surSuite: () => _charger(depuisDebut: false),
          surReessai: () => _charger(depuisDebut: true),
        ),
      ],
    );
  }
}
