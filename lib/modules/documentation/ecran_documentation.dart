import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/champ_recherche.dart';
import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'fournisseurs_documentation.dart';
import 'regles_documentation.dart';
import 'widgets/accueil_aide.dart';
import 'widgets/aucun_module.dart';
import 'widgets/section_categorie.dart';

// Centre d'aide CNX LINK, comme la page Documentation du site : accueil avec
// recherche, puis les modules rangés par catégorie. Un module s'ouvre sur sa
// propre page.
class EcranDocumentation extends ConsumerStatefulWidget {
  const EcranDocumentation({super.key});

  @override
  ConsumerState<EcranDocumentation> createState() => _EcranDocumentationState();
}

class _EcranDocumentationState extends ConsumerState<EcranDocumentation> {
  final _recherche = TextEditingController();

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chargement = ref.watch(utilisateurConnecteProvider).value == null;
    final modules = ref.watch(modulesDocumentationProvider);
    final recherche = _recherche.text;
    final categories = chercherModules(modules, recherche);

    return Scaffold(
      backgroundColor: CouleursCnx.fondEcran,
      body: Column(
        children: [
          const Entete(titre: 'Documentation', avecRetour: true),
          Expanded(
            child: chargement
                ? const AffichageChargement(forme: FormeSquelette.cartes)
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      AccueilAide(
                        champ: ChampRecherche(
                          controleur: _recherche,
                          indication: 'Rechercher un module, un geste, un écran…',
                          surChangement: (_) => setState(() {}),
                        ),
                        resultat: resumeRecherche(categories, recherche),
                      ),
                      if (categories.isEmpty) AucunModule(recherche: recherche),
                      for (final categorie in categories) SectionCategorie(categorie: categorie),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
