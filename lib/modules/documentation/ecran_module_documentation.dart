import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'contenu_documentation.dart';
import 'fournisseurs_documentation.dart';
import 'regles_documentation.dart';
import 'widgets/icone_module.dart';
import 'widgets/lien_voisin.dart';
import 'widgets/meta_module.dart';
import 'widgets/section_article.dart';
import 'widgets/sommaire_module.dart';

// Page d'un module du centre d'aide, comme sur le site : présentation, sommaire
// « Sur cette page », puis chaque article et ses points numérotés. En bas, les
// modules voisins.
class EcranModuleDocumentation extends ConsumerStatefulWidget {
  const EcranModuleDocumentation({super.key, required this.idModule});

  final String idModule;

  @override
  ConsumerState<EcranModuleDocumentation> createState() => _EcranModuleDocumentationState();
}

class _EcranModuleDocumentationState extends ConsumerState<EcranModuleDocumentation> {
  final _clesArticles = <String, GlobalKey>{};

  void _allerA(String idArticle) {
    final contexte = _clesArticles[idArticle]?.currentContext;
    if (contexte == null) return;
    final reduit = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    Scrollable.ensureVisible(
      contexte,
      duration: reduit ? Duration.zero : const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final chargement = ref.watch(utilisateurConnecteProvider).value == null;
    // Même ordre que l'accueil : catégorie, puis ordre propre.
    final ordre = regrouperParCategorie(
      ref.watch(modulesDocumentationProvider),
    ).expand((c) => c.modules).toList();
    final index = ordre.indexWhere((module) => module.id == widget.idModule);
    final module = index >= 0 ? ordre[index] : null;

    return Scaffold(
      backgroundColor: CouleursCnx.fondEcran,
      body: Column(
        children: [
          Entete(titre: module?.libelle ?? 'Documentation', avecRetour: true),
          Expanded(
            child: chargement
                ? const AffichageChargement(forme: FormeSquelette.texte)
                : module == null
                ? const AffichageVide(
                    icone: Icons.menu_book_outlined,
                    titre: 'Article introuvable',
                    texte: "Ce module de l'aide n'existe pas ou n'est pas ouvert à votre rôle.",
                  )
                : _contenu(
                    module,
                    precedent: index > 0 ? ordre[index - 1] : null,
                    suivant: index + 1 < ordre.length ? ordre[index + 1] : null,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _contenu(
    ModuleDocumentation module, {
    ModuleDocumentation? precedent,
    ModuleDocumentation? suivant,
  }) {
    final nombre = module.articles.length;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            "Centre d'aide  ›  ${module.categorie}",
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF8D97A5)),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconeModule(icone: module.icone, taille: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      module.libelle,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: CouleursCnx.texte,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      module.description,
                      style: const TextStyle(fontSize: 14, height: 1.55, color: Color(0xFF4B5563)),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        MetaModule(
                          icone: Icons.menu_book_outlined,
                          texte: '$nombre ${nombre > 1 ? 'articles' : 'article'}',
                        ),
                        MetaModule(
                          icone: Icons.schedule_rounded,
                          texte: '${estimerMinutesLecture(module)} min de lecture',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (nombre > 1) ...[
            const SizedBox(height: 20),
            SommaireModule(articles: module.articles, surChoix: _allerA),
          ],
          for (final article in module.articles) ...[
            const SizedBox(height: 18),
            SectionArticle(
              key: _clesArticles.putIfAbsent(article.id, GlobalKey.new),
              article: article,
            ),
          ],
          if (precedent != null || suivant != null) ...[
            const SizedBox(height: 26),
            Row(
              children: [
                Expanded(
                  child: precedent == null
                      ? const SizedBox()
                      : LienVoisin(sens: 'Précédent', module: precedent, versLaDroite: false),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: suivant == null
                      ? const SizedBox()
                      : LienVoisin(sens: 'Suivant', module: suivant, versLaDroite: true),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
