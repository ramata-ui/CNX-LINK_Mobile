import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'contenu_documentation.dart';
import 'ecran_documentation.dart';
import 'regles_documentation.dart';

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
    final ordre = regrouperParCategorie(ref.watch(modulesDocumentationProvider)).expand((c) => c.modules).toList();
    final index = ordre.indexWhere((module) => module.id == widget.idModule);
    final module = index >= 0 ? ordre[index] : null;

    return Scaffold(
      backgroundColor: CouleursCnx.fondEcran,
      body: Column(
        children: [
          Entete(titre: module?.libelle ?? 'Documentation', avecRetour: true),
          Expanded(
            child: chargement
                ? const AffichageChargement()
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

  Widget _contenu(ModuleDocumentation module, {ModuleDocumentation? precedent, ModuleDocumentation? suivant}) {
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
                      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: CouleursCnx.texte),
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
                        _Meta(icone: Icons.menu_book_outlined, texte: '$nombre ${nombre > 1 ? 'articles' : 'article'}'),
                        _Meta(icone: Icons.schedule_rounded, texte: '${estimerMinutesLecture(module)} min de lecture'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (nombre > 1) ...[
            const SizedBox(height: 20),
            _Sommaire(articles: module.articles, surChoix: _allerA),
          ],
          for (final article in module.articles) ...[
            const SizedBox(height: 18),
            _SectionArticle(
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
                      : _LienVoisin(sens: 'Précédent', module: precedent, versLaDroite: false),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: suivant == null ? const SizedBox() : _LienVoisin(sens: 'Suivant', module: suivant, versLaDroite: true),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icone, required this.texte});

  final IconData icone;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 15, color: CouleursCnx.texteSecondaire),
        const SizedBox(width: 5),
        Text(texte, style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire)),
      ],
    );
  }
}

// « Sur cette page » : un appui mène à l'article.
class _Sommaire extends StatelessWidget {
  const _Sommaire({required this.articles, required this.surChoix});

  final List<ArticleDocumentation> articles;
  final void Function(String idArticle) surChoix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EAED)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SUR CETTE PAGE',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.9, color: Color(0xFF9AA3AF)),
          ),
          const SizedBox(height: 4),
          for (final article in articles)
            InkWell(
              onTap: () => surChoix(article.id),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        article.titre,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: CouleursCnx.primaire),
                      ),
                    ),
                    const Icon(Icons.south_rounded, size: 16, color: CouleursCnx.primaire),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Article : titre, résumé, puis ses points en frise numérotée.
class _SectionArticle extends StatelessWidget {
  const _SectionArticle({super.key, required this.article});

  final ArticleDocumentation article;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EAED)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            article.titre,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2, color: CouleursCnx.texte),
          ),
          const SizedBox(height: 6),
          TexteDocumentation(
            texte: article.resume,
            style: const TextStyle(fontSize: 13.5, height: 1.5, color: CouleursCnx.texteSecondaire),
          ),
          const SizedBox(height: 14),
          for (final (index, etape) in article.etapes.indexed)
            _Point(numero: index + 1, etape: etape, dernier: index == article.etapes.length - 1),
        ],
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.numero, required this.etape, required this.dernier});

  final int numero;
  final EtapeDocumentation etape;
  final bool dernier;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Pastille numérotée et trait vertical qui relie les points.
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: CouleursCnx.primaireClair, shape: BoxShape.circle),
                  child: Text(
                    '$numero',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: CouleursCnx.primaire),
                  ),
                ),
                if (!dernier)
                  Expanded(child: Container(width: 1.5, margin: const EdgeInsets.symmetric(vertical: 4), color: const Color(0xFFE1EEE7))),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3, bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    etape.titre,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: CouleursCnx.texte),
                  ),
                  const SizedBox(height: 4),
                  TexteDocumentation(
                    texte: etape.texte,
                    style: const TextStyle(fontSize: 14, height: 1.55, color: CouleursCnx.texteCorps),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Texte de l'aide dont les libellés de l'interface (« Nouvelle requête »,
// « Soumettre »…) ressortent en gras, comme sur le site.
class TexteDocumentation extends StatelessWidget {
  const TexteDocumentation({super.key, required this.texte, required this.style});

  final String texte;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final morceaux = decouperLibelles(texte);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          for (final (index, morceau) in morceaux.indexed)
            index.isOdd
                ? TextSpan(
                    text: '« $morceau »',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: CouleursCnx.texte),
                  )
                : TextSpan(text: morceau),
        ],
      ),
    );
  }
}

// Module voisin, en bas de page : remplace la page courante.
class _LienVoisin extends StatelessWidget {
  const _LienVoisin({required this.sens, required this.module, required this.versLaDroite});

  final String sens;
  final ModuleDocumentation module;
  final bool versLaDroite;

  @override
  Widget build(BuildContext context) {
    final alignement = versLaDroite ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    return Material(
      color: CouleursCnx.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE8EAED)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.pushReplacement(Routes.versModuleDocumentation(module.id)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: alignement,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!versLaDroite) const Icon(Icons.arrow_back_rounded, size: 14, color: CouleursCnx.texteSecondaire),
                  Text(' $sens ', style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire)),
                  if (versLaDroite) const Icon(Icons.arrow_forward_rounded, size: 14, color: CouleursCnx.texteSecondaire),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                module.libelle,
                textAlign: versLaDroite ? TextAlign.end : TextAlign.start,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: CouleursCnx.primaire),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
