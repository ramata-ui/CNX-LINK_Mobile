import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/etats_affichage.dart';
import '../../noyau/fichiers/drive.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/depot_pipeline.dart';
import '../pipeline/regles_pipeline.dart';
import '../visite_guidee/cible_visite.dart';
import 'depot_documents.dart';
import 'donnees_documents.dart';
import 'regles_documents.dart';
import 'widgets/chemise_dossier.dart';
import 'widgets/documents_recents.dart';
import 'widgets/squelettes_documents.dart';

// Racine de l'onglet : « Mes documents » et ses grandes chemises,
// Opportunités, Offres, Projets puis Autres, selon les droits du compte.
class RacineDocuments extends ConsumerWidget {
  const RacineDocuments({
    super.key,
    required this.droits,
    required this.entreprise,
    required this.surZone,
    required this.surAutres,
  });

  final DroitsDocuments droits;
  final String? entreprise;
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
    final pipeline = etapes.isEmpty ? null : ref.watch(elementsParEtapeProvider);
    final racine = modules.isEmpty ? null : ref.watch(noeudDocumentsProvider(''));
    if (pipeline?.isLoading ?? false) return const SqueletteRacineDocuments();
    if (pipeline?.error case final erreur?) {
      return AffichageErreur(
        message: '$erreur',
        surReessai: () => ref.invalidate(elementsParEtapeProvider),
      );
    }
    final parEtape = pipeline?.value ?? const {};
    final nombreAutres = [
      for (final module in modules)
        racine?.value?.dossiers.where((d) => d.cle == module.cle).firstOrNull?.nombre ?? 0,
    ].fold(0, (a, b) => a + b);

    final chemises = [
      for (final etape in etapes)
        () {
          final elements = parEtape[etape] ?? const <ElementPipeline>[];
          return ChemiseDossier(
            titre: libellesZone[etape]!,
            details: elements.isEmpty
                ? 'Aucun élément'
                : libelleNombreElements(etape, elements.length),
            surAppui: () => surZone(etape),
          );
        }(),
      if (modules.isNotEmpty)
        ChemiseDossier(
          titre: 'Autres',
          details: droits.masqueNombres || nombreAutres == 0
              ? modules.map((m) => m.libelle).join(', ')
              : libelleNombreFichiers(nombreAutres),
          teinte: TeinteChemise.bleue,
          feuilles: 1,
          surAppui: surAutres,
        ),
    ];

    return RefreshIndicator(
      color: CouleursCnx.primaire,
      onRefresh: () async {
        ref.invalidate(affairesProvider);
        ref.invalidate(noeudDocumentsProvider);
        ref.invalidate(documentsDriveProvider);
        await ref.read(elementsParEtapeProvider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                'Mes documents',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 8),
              Text(
                '${chemises.length} dossier${chemises.length > 1 ? 's' : ''}',
                style: const TextStyle(fontSize: 14, color: CouleursCnx.texteSecondaire),
              ),
            ],
          ),
          if (entreprise != null && entreprise!.trim().isNotEmpty)
            Text(
              entreprise!,
              style: const TextStyle(fontSize: 13.5, color: CouleursCnx.texteSecondaire),
            ),
          const SizedBox(height: 14),
          CibleVisite(
            nom: 'documents-contenu',
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 170 / 136,
              children: chemises,
            ),
          ),
          DocumentsRecents(peutOuvrir: droits.ouvrir),
        ],
      ),
    );
  }
}
