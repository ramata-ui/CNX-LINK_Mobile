import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/etats_affichage.dart';
import '../pipeline/depot_pipeline.dart';
import '../pipeline/regles_pipeline.dart';
import 'depot_documents.dart';
import 'donnees_documents.dart';
import 'modeles_documents.dart';
import 'regles_documents.dart';
import 'widgets/chemise_dossier.dart';
import 'widgets/contenu_niveau.dart';
import 'widgets/squelettes_documents.dart';

// Ce que chaque niveau ouvert reçoit de l'écran : droits, affichage choisi,
// en-tête (construit avec le nombre d'éléments) et ouverture d'un document.
class ContexteNiveau {
  const ContexteNiveau({
    required this.droits,
    required this.enGrille,
    required this.triParDate,
    required this.entete,
    required this.surDocument,
  });

  final DroitsDocuments droits;
  final bool enGrille;
  final bool triParDate;
  final Widget Function(String compte) entete;
  final ValueChanged<DocumentEspace> surDocument;

  // Dossiers par nom (sinon dans l'ordre reçu), documents par nom ou du plus récent.
  List<DossierNiveau> trierDossiers(List<DossierNiveau> dossiers) => triParDate
      ? dossiers
      : ([...dossiers]..sort((a, b) => a.titre.toLowerCase().compareTo(b.titre.toLowerCase())));

  List<DocumentEspace> trierDocuments(Iterable<DocumentEspace> documents) {
    final liste = [...documents];
    if (triParDate) {
      liste.sort((a, b) => (b.envoyeLe ?? DateTime(0)).compareTo(a.envoyeLe ?? DateTime(0)));
    } else {
      liste.sort((a, b) => a.nomComplet.toLowerCase().compareTo(b.nomComplet.toLowerCase()));
    }
    return liste;
  }

  // Squelette d'un dossier qui charge, sous son en-tête.
  Widget get chargement => page(
    compte: '',
    contenu: SqueletteNiveauDocuments(enGrille: enGrille),
  );

  Widget page({required String compte, required Widget contenu}) => Column(
    children: [
      entete(compte),
      Expanded(child: contenu),
    ],
  );
}

String _pluriel(int n, String mot) => '$n $mot${n > 1 ? 's' : ''}';

// Opportunités, Offres ou Projets : les éléments de l'étape.
class VueZone extends ConsumerWidget {
  const VueZone({super.key, required this.etape, required this.contexte, required this.surElement});

  final EtapePipeline etape;
  final ContexteNiveau contexte;
  final void Function(int id, String nom) surElement;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final droits = contexte.droits;
    return AffichageAsynchrone(
      valeur: ref.watch(elementsParEtapeProvider),
      surReessai: () => ref.invalidate(elementsParEtapeProvider),
      chargement: contexte.chargement,
      contenu: (parEtape) {
        final elements = parEtape[etape] ?? const <ElementPipeline>[];
        final dossiers = [
          for (final e in elements)
            DossierNiveau(
              titre: e.nom,
              details: droits.masqueNombres
                  ? etape.libelle
                  : e.nombre > 0
                  ? libelleNombreFichiers(e.nombre)
                  : 'Aucun document',
              surAppui: () => surElement(e.id, e.nom),
            ),
        ];
        return contexte.page(
          compte: libelleNombreElements(etape, elements.length),
          contenu: elements.isEmpty
              ? AffichageVide(
                  icone: iconesEtape[etape]!,
                  titre: 'Aucun élément',
                  texte:
                      "Votre entreprise n'a pas encore ${switch (etape) {
                        EtapePipeline.opportunite => "d'opportunité",
                        EtapePipeline.offre => "d'offre",
                        EtapePipeline.projet => 'de projet',
                      }}.",
                )
              : ContenuNiveau(
                  dossiers: contexte.trierDossiers(dossiers),
                  documents: const [],
                  enGrille: contexte.enGrille,
                  surDocument: contexte.surDocument,
                  surRechargement: () async {
                    ref.invalidate(affairesProvider);
                    ref.invalidate(noeudDocumentsProvider);
                    await ref.read(elementsParEtapeProvider.future);
                  },
                ),
        );
      },
    );
  }
}

// Un élément ouvert : ses catégories.
class VueElement extends ConsumerWidget {
  const VueElement({
    super.key,
    required this.idProjet,
    required this.contexte,
    required this.surCategorie,
  });

  final int idProjet;
  final ContexteNiveau contexte;
  final void Function(String cle, String libelle) surCategorie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final droits = contexte.droits;
    final cle = (id: idProjet, avecPhases: droits.voirDocumentsPhases);
    return AffichageAsynchrone(
      valeur: ref.watch(groupesElementProvider(cle)),
      surReessai: () => ref.invalidate(documentsElementProvider(cle)),
      chargement: contexte.chargement,
      contenu: (groupes) {
        final visibles = [
          for (final groupe in groupes)
            if (groupe.documents.any(droits.voitDocument)) groupe,
        ];
        final fichiers = visibles.fold(
          0,
          (total, g) => total + g.documents.where(droits.voitDocument).length,
        );
        return contexte.page(
          compte: visibles.isEmpty
              ? ''
              : '${_pluriel(visibles.length, 'catégorie')} · ${libelleNombreFichiers(fichiers)}',
          contenu: visibles.isEmpty
              ? const AffichageVide(
                  icone: Icons.folder_open_rounded,
                  titre: 'Aucun document',
                  texte: "Rien n'a encore été déposé ici.",
                )
              : ContenuNiveau(
                  dossiers: contexte.trierDossiers([
                    for (final groupe in visibles)
                      DossierNiveau(
                        titre: groupe.libelle,
                        details: libelleNombreFichiers(
                          groupe.documents.where(droits.voitDocument).length,
                        ),
                        teinte: groupe.idCategorie == null
                            ? TeinteChemise.bleue
                            : TeinteChemise.verte,
                        surAppui: () => surCategorie(groupe.cle, groupe.libelle),
                      ),
                  ]),
                  documents: const [],
                  enGrille: contexte.enGrille,
                  surDocument: contexte.surDocument,
                  surRechargement: () => ref.refresh(documentsElementProvider(cle).future),
                ),
        );
      },
    );
  }
}

// Une catégorie d'un élément : ses documents.
class VueCategorie extends ConsumerWidget {
  const VueCategorie({
    super.key,
    required this.idProjet,
    required this.cle,
    required this.contexte,
  });

  final int idProjet;
  final String cle;
  final ContexteNiveau contexte;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final droits = contexte.droits;
    final cleElement = (id: idProjet, avecPhases: droits.voirDocumentsPhases);
    return AffichageAsynchrone(
      valeur: ref.watch(groupesElementProvider(cleElement)),
      surReessai: () => ref.invalidate(documentsElementProvider(cleElement)),
      chargement: contexte.chargement,
      contenu: (groupes) {
        final documents = contexte.trierDocuments(
          (groupes.where((g) => g.cle == cle).firstOrNull?.documents ?? const <DocumentEspace>[])
              .where(droits.voitDocument),
        );
        return contexte.page(
          compte: documents.isEmpty ? '' : libelleNombreFichiers(documents.length),
          contenu: documents.isEmpty
              ? const AffichageVide(
                  icone: Icons.folder_open_rounded,
                  titre: 'Aucun document',
                  texte: 'Plus aucun document dans cette catégorie.',
                )
              : ContenuNiveau(
                  dossiers: const [],
                  documents: documents,
                  enGrille: contexte.enGrille,
                  surDocument: contexte.surDocument,
                  surRechargement: () => ref.refresh(documentsElementProvider(cleElement).future),
                ),
        );
      },
    );
  }
}

// « Autres » : Requêtes, Rendez-vous, Annonces selon les droits.
class VueAutres extends ConsumerWidget {
  const VueAutres({super.key, required this.contexte, required this.surModule});

  final ContexteNiveau contexte;
  final void Function(String cle, String libelle) surModule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modules = contexte.droits.modules;
    return AffichageAsynchrone(
      valeur: ref.watch(noeudDocumentsProvider('')),
      surReessai: () => ref.invalidate(noeudDocumentsProvider('')),
      chargement: contexte.chargement,
      contenu: (racine) => contexte.page(
        compte: _pluriel(modules.length, 'dossier'),
        contenu: ContenuNiveau(
          dossiers: [
            for (final module in modules)
              () {
                final dossier = racine.dossiers.where((d) => d.cle == module.cle).firstOrNull;
                final nombre = dossier?.nombre ?? 0;
                return DossierNiveau(
                  titre: module.libelle,
                  details: nombre > 0 ? libelleNombreFichiers(nombre) : 'Aucun document',
                  teinte: TeinteChemise.bleue,
                  surAppui: () => surModule(dossier?.cle ?? module.cle, module.libelle),
                );
              }(),
          ],
          documents: const [],
          enGrille: contexte.enGrille,
          surDocument: contexte.surDocument,
          surRechargement: () => ref.refresh(noeudDocumentsProvider('').future),
        ),
      ),
    );
  }
}

// Requêtes, Rendez-vous, Annonces : dossiers et documents tels que le serveur les range.
class VueNoeud extends ConsumerWidget {
  const VueNoeud({super.key, required this.cle, required this.contexte, required this.surDossier});

  final String cle;
  final ContexteNiveau contexte;
  final void Function(String cle, String libelle) surDossier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AffichageAsynchrone(
      valeur: ref.watch(noeudDocumentsProvider(cle)),
      surReessai: () => ref.invalidate(noeudDocumentsProvider(cle)),
      chargement: contexte.chargement,
      contenu: (noeud) {
        final vide = noeud.dossiers.isEmpty && noeud.documents.isEmpty;
        return contexte.page(
          compte: [
            if (noeud.dossiers.isNotEmpty) _pluriel(noeud.dossiers.length, 'dossier'),
            if (noeud.documents.isNotEmpty) libelleNombreFichiers(noeud.documents.length),
          ].join(' · '),
          contenu: vide
              ? const AffichageVide(
                  icone: Icons.folder_open_rounded,
                  titre: 'Aucun document',
                  texte: "Rien n'a encore été déposé ni épinglé ici.",
                )
              : ContenuNiveau(
                  dossiers: contexte.trierDossiers([
                    for (final dossier in noeud.dossiers)
                      DossierNiveau(
                        titre: dossier.libelle,
                        details: libelleNombreFichiers(dossier.nombre),
                        teinte: TeinteChemise.bleue,
                        surAppui: () => surDossier(dossier.cle, dossier.libelle),
                      ),
                  ]),
                  documents: contexte.trierDocuments(noeud.documents),
                  enGrille: contexte.enGrille,
                  surDocument: contexte.surDocument,
                  surRechargement: () => ref.refresh(noeudDocumentsProvider(cle).future),
                ),
        );
      },
    );
  }
}
