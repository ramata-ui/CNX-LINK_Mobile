import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/configuration/environnement.dart';
import '../../noyau/fichiers/gestion_fichiers.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/depot_pipeline.dart';
import '../pipeline/modeles_pipeline.dart';
import '../pipeline/regles_pipeline.dart';
import '../visite_guidee/cible_visite.dart';
import 'depot_documents.dart';
import 'modeles_documents.dart';
import 'regles_documents.dart';

// Onglet Documents, comme le module Documents du site web côté client :
//   Mes documents
//     ├ Opportunités / Offres / Projets (selon les droits)
//     │   └ Élément └ Catégorie └ Documents
//     └ Autres : Requêtes, Rendez-vous, Annonces (arbre du serveur)
// Consultation seule ; un appui sur un document l'ouvre si le compte peut télécharger.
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
  int? _idEnCours;

  void _ouvrirNiveau(_Niveau niveau) => setState(() => _chemin.add(niveau));

  void _revenirA(int longueur) => setState(() => _chemin.removeRange(longueur, _chemin.length));

  Future<void> _ouvrirDocument(DocumentEspace document) async {
    setState(() => _idEnCours = document.id);
    final resultat = await ref
        .read(gestionFichiersProvider)
        .ouvrir(adresses: ['/documents/${document.id}/download'], nom: document.nomComplet);
    if (!mounted) return;
    setState(() => _idEnCours = null);
    if (resultat case Echec(:final erreur)) afficherMessage(context, erreur.message, erreur: true);
  }

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;

    // Le bouton retour du téléphone remonte d'un niveau avant de quitter l'onglet.
    return PopScope(
      canPop: _chemin.isEmpty,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) _revenirA(_chemin.length - 1);
      },
      child: Column(
        children: [
          const Entete(titre: 'Documents'),
          Expanded(
            child: utilisateur == null
                ? const AffichageChargement()
                : _contenu(utilisateur, DroitsDocuments.de(utilisateur)),
          ),
        ],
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
    return Column(
      children: [
        // L'entreprise est mise en avant à la racine ; plus bas, le fil d'Ariane part d'elle.
        if (niveau == null)
          _BandeauEntreprise(utilisateur: utilisateur)
        else
          CibleVisite(
            nom: 'documents-chemin',
            child: _FilAriane(
              racine: _nomEntreprise(utilisateur),
              chemin: [for (final n in _chemin) n.libelle],
              surEtape: _revenirA,
            ),
          ),
        Expanded(
          child: switch (niveau) {
            null => CibleVisite(
              nom: 'documents-contenu',
              child: _VueRacine(
                droits: droits,
                surZone: (e) => _ouvrirNiveau(_Zone(e)),
                surAutres: () => _ouvrirNiveau(const _Autres()),
              ),
            ),
            _Zone(:final etape) => _VueZone(
              etape: etape,
              droits: droits,
              surElement: (id, nom) => _ouvrirNiveau(_Element(id, nom)),
            ),
            _Element(:final id) => _VueElement(
              idProjet: id,
              droits: droits,
              surCategorie: (cle, libelle) => _ouvrirNiveau(_Categorie(cle, libelle)),
            ),
            _Categorie(:final cle) => _VueCategorie(
              idProjet: (_chemin[_chemin.length - 2] as _Element).id,
              cle: cle,
              droits: droits,
              idEnCours: _idEnCours,
              surDocument: _ouvrirDocument,
            ),
            _Autres() => _VueAutres(
              droits: droits,
              surModule: (cle, libelle) => _ouvrirNiveau(_Noeud(cle, libelle)),
            ),
            _Noeud(:final cle) => _VueNoeud(
              cle: cle,
              droits: droits,
              idEnCours: _idEnCours,
              surDossier: (cle, libelle) => _ouvrirNiveau(_Noeud(cle, libelle)),
              surDocument: _ouvrirDocument,
            ),
          },
        ),
      ],
    );
  }
}

String _nomEntreprise(Utilisateur utilisateur) {
  final nom = utilisateur.entreprise?.trim() ?? '';
  return nom.isEmpty ? 'Mes documents' : nom;
}

// ----- Niveaux -----

class _VueRacine extends ConsumerWidget {
  const _VueRacine({required this.droits, required this.surZone, required this.surAutres});

  final DroitsDocuments droits;
  final ValueChanged<EtapePipeline> surZone;
  final VoidCallback surAutres;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etapes = droits.etapes;
    final modules = droits.modules;
    if (etapes.isEmpty && modules.isEmpty) {
      return const AffichageVide(
        icone: Icons.folder_off_outlined,
        titre: 'Aucun espace',
        texte: 'Votre rôle ne donne accès à aucun espace documentaire.',
      );
    }
    final pipeline = etapes.isEmpty ? null : ref.watch(_elementsParEtapeProvider);
    final racine = modules.isEmpty ? null : ref.watch(noeudDocumentsProvider(''));
    if (pipeline?.isLoading ?? false) return const AffichageChargement();
    if (pipeline?.error case final erreur?) {
      return AffichageErreur(
        message: '$erreur',
        surReessai: () => ref.invalidate(_elementsParEtapeProvider),
      );
    }
    final parEtape = pipeline?.value ?? const {};
    final nombreAutres = [
      for (final module in modules)
        racine?.value?.dossiers.where((d) => d.cle == module.cle).firstOrNull?.nombre ?? 0,
    ].fold(0, (a, b) => a + b);

    return _Liste(
      surRechargement: () async {
        ref.invalidate(affairesProvider);
        ref.invalidate(noeudDocumentsProvider);
        await ref.read(_elementsParEtapeProvider.future);
      },
      enfants: [
        for (final etape in etapes)
          () {
            final elements = parEtape[etape] ?? const <_ElementPipeline>[];
            final fichiers = elements.fold(0, (somme, e) => somme + e.nombre);
            return _CarteDossier(
              icone: iconesEtape[etape]!,
              couleur: couleursEtape[etape]!,
              titre: libellesZone[etape]!,
              details: elements.isEmpty
                  ? 'Aucun élément'
                  : droits.masqueNombres
                  ? libelleNombreElements(etape, elements.length)
                  : '${libelleNombreElements(etape, elements.length)} · ${fichiers > 0 ? libelleNombreFichiers(fichiers) : 'aucun document'}',
              surAppui: () => surZone(etape),
            );
          }(),
        if (modules.isNotEmpty)
          _CarteDossier(
            icone: Icons.folder_open_rounded,
            couleur: const Color(0xFF354155),
            titre: 'Autres',
            details:
                '${modules.map((m) => m.libelle).join(', ')} · '
                '${nombreAutres > 0 ? libelleNombreFichiers(nombreAutres) : 'aucun document'}',
            surAppui: surAutres,
          ),
      ],
    );
  }
}

class _VueZone extends ConsumerWidget {
  const _VueZone({required this.etape, required this.droits, required this.surElement});

  final EtapePipeline etape;
  final DroitsDocuments droits;
  final void Function(int id, String nom) surElement;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AffichageAsynchrone(
      valeur: ref.watch(_elementsParEtapeProvider),
      surReessai: () => ref.invalidate(_elementsParEtapeProvider),
      contenu: (parEtape) {
        final elements = [...?parEtape[etape]];
        // Sans nombres affichés : ordre alphabétique seul.
        if (droits.masqueNombres) {
          elements.sort((a, b) => a.nom.toLowerCase().compareTo(b.nom.toLowerCase()));
        }
        if (elements.isEmpty) {
          final mot = switch (etape) {
            EtapePipeline.opportunite => "d'opportunité",
            EtapePipeline.offre => "d'offre",
            EtapePipeline.projet => 'de projet',
          };
          return AffichageVide(
            icone: iconesEtape[etape]!,
            titre: 'Aucun élément',
            texte: "Votre entreprise n'a pas encore $mot.",
          );
        }
        return _Liste(
          compte: libelleNombreElements(etape, elements.length),
          surRechargement: () async {
            ref.invalidate(affairesProvider);
            ref.invalidate(noeudDocumentsProvider);
            await ref.read(_elementsParEtapeProvider.future);
          },
          enfants: [
            for (final element in elements)
              _CarteDossier(
                icone: Icons.folder_rounded,
                couleur: couleursEtape[etape]!,
                titre: element.nom,
                details: droits.masqueNombres
                    ? etape.libelle
                    : element.nombre > 0
                    ? libelleNombreFichiers(element.nombre)
                    : 'Aucun document',
                surAppui: () => surElement(element.id, element.nom),
              ),
          ],
        );
      },
    );
  }
}

class _VueElement extends ConsumerWidget {
  const _VueElement({required this.idProjet, required this.droits, required this.surCategorie});

  final int idProjet;
  final DroitsDocuments droits;
  final void Function(String cle, String libelle) surCategorie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cle = (id: idProjet, avecPhases: droits.voirDocumentsPhases);
    return AffichageAsynchrone(
      valeur: ref.watch(_groupesElementProvider(cle)),
      surReessai: () => ref.invalidate(documentsElementProvider(cle)),
      contenu: (groupes) {
        final visibles = [
          for (final groupe in groupes)
            if (groupe.documents.any(droits.voitDocument)) groupe,
        ];
        if (visibles.isEmpty) {
          return const AffichageVide(
            icone: Icons.folder_open_rounded,
            titre: 'Aucun document',
            texte: "Rien n'a encore été déposé ici.",
          );
        }
        return _Liste(
          compte: '${visibles.length} catégorie${visibles.length > 1 ? 's' : ''}',
          surRechargement: () => ref.refresh(documentsElementProvider(cle).future),
          enfants: [
            for (final groupe in visibles)
              _CarteDossier(
                icone: Icons.folder_rounded,
                couleur: groupe.idCategorie == null
                    ? const Color(0xFF8D97A5)
                    : CouleursCnx.primaireVif,
                titre: groupe.libelle,
                details: libelleNombreFichiers(groupe.documents.where(droits.voitDocument).length),
                surAppui: () => surCategorie(groupe.cle, groupe.libelle),
              ),
          ],
        );
      },
    );
  }
}

class _VueCategorie extends ConsumerWidget {
  const _VueCategorie({
    required this.idProjet,
    required this.cle,
    required this.droits,
    required this.idEnCours,
    required this.surDocument,
  });

  final int idProjet;
  final String cle;
  final DroitsDocuments droits;
  final int? idEnCours;
  final ValueChanged<DocumentEspace> surDocument;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cleElement = (id: idProjet, avecPhases: droits.voirDocumentsPhases);
    return AffichageAsynchrone(
      valeur: ref.watch(_groupesElementProvider(cleElement)),
      surReessai: () => ref.invalidate(documentsElementProvider(cleElement)),
      contenu: (groupes) {
        final documents =
            (groupes.where((g) => g.cle == cle).firstOrNull?.documents ?? const <DocumentEspace>[])
                .where(droits.voitDocument)
                .toList();
        if (documents.isEmpty) {
          return const AffichageVide(
            icone: Icons.folder_open_rounded,
            titre: 'Aucun document',
            texte: 'Plus aucun document dans cette catégorie.',
          );
        }
        return _Liste(
          compte: '${documents.length} document${documents.length > 1 ? 's' : ''}',
          surRechargement: () => ref.refresh(documentsElementProvider(cleElement).future),
          enfants: [
            for (final document in documents)
              _LigneDocument(
                document: document,
                avecOrigine: true,
                peutOuvrir: droits.ouvrir,
                enCours: idEnCours == document.id,
                surAppui: idEnCours == null ? () => surDocument(document) : null,
              ),
          ],
        );
      },
    );
  }
}

class _VueAutres extends ConsumerWidget {
  const _VueAutres({required this.droits, required this.surModule});

  final DroitsDocuments droits;
  final void Function(String cle, String libelle) surModule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AffichageAsynchrone(
      valeur: ref.watch(noeudDocumentsProvider('')),
      surReessai: () => ref.invalidate(noeudDocumentsProvider('')),
      contenu: (racine) => _Liste(
        surRechargement: () => ref.refresh(noeudDocumentsProvider('').future),
        enfants: [
          for (final module in droits.modules)
            () {
              final dossier = racine.dossiers.where((d) => d.cle == module.cle).firstOrNull;
              final nombre = dossier?.nombre ?? 0;
              return _CarteDossier(
                icone: module.icone,
                couleur: module.couleur,
                titre: module.libelle,
                details: nombre > 0 ? libelleNombreFichiers(nombre) : 'Aucun document',
                surAppui: () => surModule(dossier?.cle ?? module.cle, module.libelle),
              );
            }(),
        ],
      ),
    );
  }
}

// Requêtes, Rendez-vous, Annonces : dossiers et documents tels que le serveur les range.
class _VueNoeud extends ConsumerWidget {
  const _VueNoeud({
    required this.cle,
    required this.droits,
    required this.idEnCours,
    required this.surDossier,
    required this.surDocument,
  });

  final String cle;
  final DroitsDocuments droits;
  final int? idEnCours;
  final void Function(String cle, String libelle) surDossier;
  final ValueChanged<DocumentEspace> surDocument;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AffichageAsynchrone(
      valeur: ref.watch(noeudDocumentsProvider(cle)),
      surReessai: () => ref.invalidate(noeudDocumentsProvider(cle)),
      contenu: (noeud) {
        if (noeud.dossiers.isEmpty && noeud.documents.isEmpty) {
          return const AffichageVide(
            icone: Icons.folder_open_rounded,
            titre: 'Aucun document',
            texte: "Rien n'a encore été déposé ni épinglé ici.",
          );
        }
        return _Liste(
          compte: [
            if (noeud.dossiers.isNotEmpty)
              '${noeud.dossiers.length} dossier${noeud.dossiers.length > 1 ? 's' : ''}',
            if (noeud.documents.isNotEmpty)
              '${noeud.documents.length} document${noeud.documents.length > 1 ? 's' : ''}',
          ].join(' · '),
          surRechargement: () => ref.refresh(noeudDocumentsProvider(cle).future),
          enfants: [
            for (final dossier in noeud.dossiers)
              _CarteDossier(
                icone: Icons.folder_rounded,
                couleur: couleurDossier(dossier.cle),
                titre: dossier.libelle,
                details: libelleNombreFichiers(dossier.nombre),
                surAppui: () => surDossier(dossier.cle, dossier.libelle),
              ),
            for (final document in noeud.documents)
              _LigneDocument(
                document: document,
                peutOuvrir: droits.ouvrir,
                enCours: idEnCours == document.id,
                surAppui: idEnCours == null ? () => surDocument(document) : null,
              ),
          ],
        );
      },
    );
  }
}

// ----- Données calculées -----

class _ElementPipeline {
  const _ElementPipeline({required this.id, required this.nom, required this.nombre});

  final int id;
  final String nom;
  final int nombre;
}

// Éléments du pipeline par étape : ceux de l'arbre (avec leur nombre de
// documents) et ceux encore sans document ; d'abord ceux qui en ont, puis par nom.
final _elementsParEtapeProvider =
    FutureProvider.autoDispose<Map<EtapePipeline, List<_ElementPipeline>>>((ref) async {
      final affaires = await ref.watch(affairesProvider.future);
      final pipeline = await ref.watch(noeudDocumentsProvider('module:pipeline').future);
      final parId = {for (final affaire in affaires) affaire.id: affaire};
      final nombres = <int, int>{};
      for (final dossier in pipeline.dossiers) {
        final id = int.tryParse(RegExp(r'^project:(\d+)$').firstMatch(dossier.cle)?.group(1) ?? '');
        if (id != null) nombres[id] = dossier.nombre;
      }
      final parEtape = <EtapePipeline, List<_ElementPipeline>>{};
      final ids = {...nombres.keys, ...parId.keys};
      for (final id in ids) {
        final AffairePipeline? affaire = parId[id];
        final etape = affaire == null ? EtapePipeline.projet : etapeDe(affaire);
        final libelle =
            affaire?.nom ?? pipeline.dossiers.firstWhere((d) => d.cle == 'project:$id').libelle;
        (parEtape[etape] ??= []).add(
          _ElementPipeline(id: id, nom: libelle, nombre: nombres[id] ?? 0),
        );
      }
      for (final liste in parEtape.values) {
        liste.sort((a, b) {
          final avecDocuments = (b.nombre > 0 ? 1 : 0) - (a.nombre > 0 ? 1 : 0);
          return avecDocuments != 0
              ? avecDocuments
              : a.nom.toLowerCase().compareTo(b.nom.toLowerCase());
        });
      }
      return parEtape;
    });

final _groupesElementProvider = FutureProvider.autoDispose
    .family<List<GroupeCategorie>, ({int id, bool avecPhases})>((ref, cle) async {
      final documents = await ref.watch(documentsElementProvider(cle).future);
      final categories = await ref.watch(categoriesDocumentsProvider.future);
      return grouperParCategorie(documents, categories);
    });

// ----- Composants -----

// Bandeau de l'entreprise en haut de l'onglet : logo (ou initiales), nom et
// « Espace documentaire », pour qu'on sache tout de suite à qui sont ces documents.
class _BandeauEntreprise extends StatelessWidget {
  const _BandeauEntreprise({required this.utilisateur});

  final Utilisateur utilisateur;

  static const _palette = [
    Color(0xFF077A44),
    Color(0xFF3B4BB8),
    Color(0xFFB4531F),
    Color(0xFF7C3AED),
    Color(0xFF0891B2),
    Color(0xFFB53434),
    Color(0xFF354155),
    Color(0xFFA16207),
  ];

  // Initiales comme sur le site web : « DEV SEEG » → « DS ».
  static String _initiales(String libelle) {
    final mots = libelle
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
        .split(RegExp(r'\s+'))
        .where((m) => m.isNotEmpty)
        .toList();
    if (mots.isEmpty) return '?';
    final texte = mots.length > 1
        ? '${mots[0][0]}${mots[1][0]}'
        : mots[0].substring(0, mots[0].length < 2 ? mots[0].length : 2);
    return texte.toUpperCase();
  }

  // Couleur stable d'après le nom, même calcul que le site web.
  static Color _couleur(String libelle) {
    var hache = 7;
    for (final code in libelle.runes) {
      hache = (hache * 31 + code) & 0xFFFFFFFF;
    }
    return _palette[hache % _palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final nom = _nomEntreprise(utilisateur);
    final logo = utilisateur.logoEntreprise;
    final couleur = _couleur(nom);
    final initiales = Text(
      _initiales(nom),
      style: TextStyle(color: couleur, fontSize: 18, fontWeight: FontWeight.w800),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [CouleursCnx.primaireFonce, CouleursCnx.primaire],
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: logo == null
                  ? initiales
                  : Image.network(
                      Environnement.urlFichier(logo),
                      width: 52,
                      height: 52,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => initiales,
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ESPACE DOCUMENTAIRE',
                    style: TextStyle(
                      color: Color(0xCCFFFFFF),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    nom,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  if (utilisateur.libelleRole.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      utilisateur.libelleRole,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12.5),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilAriane extends StatelessWidget {
  const _FilAriane({required this.racine, required this.chemin, required this.surEtape});

  final String racine;
  final List<String> chemin;

  // Longueur du chemin à garder : 0 revient à la racine.
  final ValueChanged<int> surEtape;

  @override
  Widget build(BuildContext context) {
    final etapes = [racine, ...chemin];
    return Container(
      width: double.infinity,
      color: CouleursCnx.surface,
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      // reverse : un long chemin montre toujours le dernier dossier ; la largeur
      // minimale garde un chemin court calé à gauche au lieu du coin droit.
      child: LayoutBuilder(
        builder: (context, contraintes) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: contraintes.maxWidth),
            child: Row(
              children: [
                for (final (index, libelle) in etapes.indexed) ...[
                  if (index > 0)
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: CouleursCnx.texteSecondaire,
                    ),
                  TextButton.icon(
                    onPressed: index == etapes.length - 1 ? null : () => surEtape(index),
                    // L'entreprise reste repérable en tête du chemin.
                    icon: index == 0 ? const Icon(Icons.business_rounded, size: 16) : null,
                    style: TextButton.styleFrom(
                      foregroundColor: CouleursCnx.primaire,
                      disabledForegroundColor: CouleursCnx.texte,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 36),
                    ),
                    label: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Text(
                        libelle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: index == 0 || index == etapes.length - 1
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Liste d'un niveau, comme la maquette : un seul bloc blanc arrondi, une ligne
// par dossier ou document, séparées par un trait fin.
class _Liste extends StatelessWidget {
  const _Liste({required this.enfants, required this.surRechargement, this.compte});

  final List<Widget> enfants;
  final Future<void> Function() surRechargement;
  final String? compte;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: CouleursCnx.primaire,
      onRefresh: surRechargement,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          if (compte != null && compte!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10, left: 2),
              child: Text(
                compte!.toUpperCase(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: CouleursCnx.texteSecondaire,
                ),
              ),
            ),
          if (enfants.isNotEmpty)
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: CouleursCnx.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFEDEFF2)),
              ),
              child: Column(
                children: [
                  for (final (index, enfant) in enfants.indexed) ...[
                    if (index > 0) const Divider(height: 1, thickness: 1, color: Color(0xFFF1F2F4)),
                    enfant,
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// Pastille d'icône teintée, 40 × 40, comme la maquette.
class _Pastille extends StatelessWidget {
  const _Pastille({required this.icone, required this.couleur});

  final IconData icone;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icone, color: couleur, size: 21),
    );
  }
}

class _CarteDossier extends StatelessWidget {
  const _CarteDossier({
    required this.icone,
    required this.couleur,
    required this.titre,
    required this.details,
    required this.surAppui,
  });

  final IconData icone;
  final Color couleur;
  final String titre;
  final String details;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: surAppui,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 66),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              _Pastille(icone: icone, couleur: couleur),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      details,
                      style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: CouleursCnx.texteSecondaire),
            ],
          ),
        ),
      ),
    );
  }
}

class _LigneDocument extends StatelessWidget {
  const _LigneDocument({
    required this.document,
    required this.peutOuvrir,
    required this.enCours,
    required this.surAppui,
    this.avecOrigine = false,
  });

  final DocumentEspace document;
  final bool peutOuvrir;
  final bool enCours;
  final VoidCallback? surAppui;
  final bool avecOrigine;

  static (IconData, Color) _icone(String extension) => switch (extension) {
    'pdf' => (Icons.picture_as_pdf_outlined, const Color(0xFFB53434)),
    'jpg' || 'jpeg' || 'png' || 'gif' || 'webp' => (Icons.image_outlined, const Color(0xFF7C3AED)),
    'mp4' || 'mov' || 'webm' => (Icons.movie_outlined, const Color(0xFF0891B2)),
    'xls' || 'xlsx' || 'csv' => (Icons.table_chart_outlined, const Color(0xFF077A44)),
    'doc' || 'docx' => (Icons.article_outlined, const Color(0xFF3B4BB8)),
    'ppt' || 'pptx' => (Icons.slideshow_outlined, const Color(0xFFB4531F)),
    _ => (Icons.description_outlined, const Color(0xFF354155)),
  };

  static String _taille(int octets) {
    if (octets < 1024) return '$octets o';
    if (octets < 1024 * 1024) return '${(octets / 1024).round()} Ko';
    return '${(octets / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} Mo';
  }

  @override
  Widget build(BuildContext context) {
    final (icone, couleur) = _icone(document.extensionFichier);
    final details = [
      if (avecOrigine && document.origine.isNotEmpty) document.origine,
      if (document.epingle && document.libelleSource != null) 'Épinglé · ${document.libelleSource}',
      if (document.envoyeLe != null) FormatCnx.date(document.envoyeLe),
      if (document.taille != null && document.taille! > 0) _taille(document.taille!),
      ?document.envoyePar,
    ].join(' · ');

    return InkWell(
      onTap: peutOuvrir ? surAppui : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 66),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              _Pastille(icone: icone, couleur: couleur),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      document.nomComplet,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        details,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (enCours)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (peutOuvrir)
                const Icon(Icons.download_rounded, size: 20, color: CouleursCnx.primaire),
            ],
          ),
        ),
      ),
    );
  }
}
