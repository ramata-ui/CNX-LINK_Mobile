import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fichiers/gestion_fichiers.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/regles_pipeline.dart';
import '../visite_guidee/cible_visite.dart';
import 'depot_documents.dart';
import 'donnees_documents.dart';
import 'etat_dossier_documents.dart';
import 'modeles_documents.dart';
import 'racine_documents.dart';
import 'regles_documents.dart';
import 'vues_documents.dart';
import 'widgets/entete_niveau.dart';
import 'widgets/feuille_depot.dart';
import 'widgets/feuille_document.dart';
import 'widgets/squelettes_documents.dart';

// Onglet Documents, comme le module Documents du site web côté client :
//   Mes documents
//     ├ Opportunités / Offres / Projets (selon les droits)
//     │   └ Élément └ Catégorie └ Documents
//     └ Autres : Requêtes, Rendez-vous, Annonces (arbre du serveur)
// Grandes chemises à la racine ; dans un dossier, grille ou liste et tri par
// nom ou date ; un document ouvre son détail. Dans une opportunité, une offre
// ou un projet ouvert, le « + » dépose dans sa rubrique « Documents » (avec le
// droit). Pas d'espace utilisé : le site le réserve à « Mon Drive », hors client.
class EcranDocuments extends ConsumerStatefulWidget {
  const EcranDocuments({super.key});

  @override
  ConsumerState<EcranDocuments> createState() => _EcranDocumentsState();
}

// Niveaux de la navigation, gardés comme un fil d'Ariane.
sealed class _Niveau {
  const _Niveau(this.libelle);

  final String libelle;
}

class _Zone extends _Niveau {
  _Zone(this.etape) : super(libellesZone[etape]!);

  final EtapePipeline etape;
}

class _Element extends _Niveau {
  const _Element(this.id, super.libelle);

  final int id;
}

class _Categorie extends _Niveau {
  const _Categorie(this.cle, super.libelle);

  final String cle;
}

class _Autres extends _Niveau {
  const _Autres() : super('Autres');
}

class _Noeud extends _Niveau {
  const _Noeud(this.cle, super.libelle);

  final String cle;
}

class _EcranDocumentsState extends ConsumerState<EcranDocuments> {
  final List<_Niveau> _chemin = [];
  bool _enGrille = true;
  bool _triParDate = false;

  void _ouvrirNiveau(_Niveau niveau) {
    setState(() => _chemin.add(niveau));
    _signalerDossier();
  }

  void _revenirA(int longueur) {
    setState(() => _chemin.removeRange(longueur, _chemin.length));
    _signalerDossier();
  }

  // Dans un dossier, la barre du bas se cache (voir CoquillePrincipale).
  void _signalerDossier() =>
      ref.read(dossierDocumentsOuvertProvider.notifier).definir(_chemin.isNotEmpty);

  // Élément du pipeline ouvert (ou dont une catégorie est ouverte), où l'on peut déposer.
  _Element? get _elementOuvert => _chemin.whereType<_Element>().lastOrNull;

  Future<void> _ouvrirDocument(DocumentEspace document) async {
    afficherMessage(context, 'Ouverture de « ${document.nomComplet} »…');
    final resultat = await ref
        .read(gestionFichiersProvider)
        .ouvrir(adresses: ['/documents/${document.id}/download'], nom: document.nomComplet);
    if (!mounted) return;
    if (resultat case Echec(:final erreur)) afficherMessage(context, erreur.message, erreur: true);
  }

  void _detail(DocumentEspace document, DroitsDocuments droits) => ouvrirDetailDocument(
    context,
    document: document,
    dossier: [for (final n in _chemin) n.libelle].join(' › '),
    peutOuvrir: droits.ouvrir,
    surOuvrir: () => _ouvrirDocument(document),
  );

  Future<void> _deposer(_Element element) async {
    final depose = await ouvrirDepotDocuments(
      context,
      idElement: element.id,
      nomElement: element.libelle,
    );
    if (!depose || !mounted) return;
    ref.invalidate(documentsElementProvider);
    ref.invalidate(noeudDocumentsProvider);
    ref.invalidate(elementsParEtapeProvider);
  }

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final droits = utilisateur == null ? null : DroitsDocuments.de(utilisateur);
    final element = _elementOuvert;

    // Le bouton retour du téléphone remonte d'un niveau avant de quitter l'onglet.
    return PopScope(
      canPop: _chemin.isEmpty,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) _revenirA(_chemin.length - 1);
      },
      child: ColoredBox(
        color: _chemin.isEmpty ? const Color(0xFFF4F6F5) : CouleursCnx.surface,
        child: Stack(
          children: [
            Column(
              children: [
                // L'en-tête de l'appli reste en haut à tous les niveaux (il gère la
                // barre d'état) ; dans un dossier, la flèche retour prend la place du titre.
                Entete(
                  titre: _chemin.isEmpty ? 'Documents' : '',
                  surRetour: _chemin.isEmpty ? null : () => _revenirA(_chemin.length - 1),
                ),
                Expanded(
                  child: utilisateur == null || droits == null
                      ? const SqueletteRacineDocuments()
                      : _contenu(utilisateur, droits),
                ),
              ],
            ),
            if (element != null && (droits?.deposer ?? false))
              Positioned(
                right: 18,
                bottom: 18,
                child: FloatingActionButton(
                  heroTag: 'deposer-documents',
                  tooltip: 'Déposer des documents',
                  onPressed: () => _deposer(element),
                  backgroundColor: CouleursCnx.primaire,
                  foregroundColor: Colors.white,
                  shape: const CircleBorder(),
                  child: const Icon(Icons.add_rounded, size: 28),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _contenu(Utilisateur utilisateur, DroitsDocuments droits) {
    if (!droits.voir) {
      return const AffichageVide(
        icone: Icons.folder_off_outlined,
        titre: 'Documents non disponibles',
        texte: 'Votre rôle ne donne pas accès aux documents de votre entreprise.',
      );
    }
    final niveau = _chemin.lastOrNull;
    if (niveau == null) {
      return RacineDocuments(
        droits: droits,
        entreprise: utilisateur.entreprise,
        surZone: (e) => _ouvrirNiveau(_Zone(e)),
        surAutres: () => _ouvrirNiveau(const _Autres()),
      );
    }
    final contexte = ContexteNiveau(
      droits: droits,
      enGrille: _enGrille,
      triParDate: _triParDate,
      surDocument: (document) => _detail(document, droits),
      entete: (compte) => CibleVisite(
        nom: 'documents-chemin',
        child: EnteteNiveau(
          chemin: ['Mes documents', for (final n in _chemin.take(_chemin.length - 1)) n.libelle],
          titre: niveau.libelle,
          compte: compte,
          enGrille: _enGrille,
          triParDate: _triParDate,
          surEtape: _revenirA,
          surGrille: (grille) => setState(() => _enGrille = grille),
          surTri: () => setState(() => _triParDate = !_triParDate),
        ),
      ),
    );
    return switch (niveau) {
      _Zone(:final etape) => VueZone(
        etape: etape,
        contexte: contexte,
        surElement: (id, nom) => _ouvrirNiveau(_Element(id, nom)),
      ),
      _Element(:final id) => VueElement(
        idProjet: id,
        contexte: contexte,
        surCategorie: (cle, libelle) => _ouvrirNiveau(_Categorie(cle, libelle)),
      ),
      _Categorie(:final cle) => VueCategorie(
        idProjet: _elementOuvert!.id,
        cle: cle,
        contexte: contexte,
      ),
      _Autres() => VueAutres(
        contexte: contexte,
        surModule: (cle, libelle) => _ouvrirNiveau(_Noeud(cle, libelle)),
      ),
      _Noeud(:final cle) => VueNoeud(
        cle: cle,
        contexte: contexte,
        surDossier: (cle, libelle) => _ouvrirNiveau(_Noeud(cle, libelle)),
      ),
    };
  }
}
