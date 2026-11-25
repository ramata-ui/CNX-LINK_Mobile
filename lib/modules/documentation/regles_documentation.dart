import 'contenu_documentation.dart';

// Règles du centre d'aide, reprises du site web
// (fonctionnalites/documentation/utilitaires/documentation.ts).

const _ordreCategories = ['Pilotage', 'Administration', 'Compte'];
const _motsLusParMinute = 200;

// Modules d'une même catégorie, pour l'affichage en liste.
typedef CategorieDocumentation = ({String categorie, List<ModuleDocumentation> modules});

// Ne garde que les points des blocs que le lecteur voit dans l'application
// (même privilège ou même permission que le bloc) ; un article sans point
// restant disparaît, un module sans article aussi.
List<ModuleDocumentation> filtrerParDroits(
  List<ModuleDocumentation> modules,
  bool Function(String privilege) aLeDroit, [
  bool Function(String permission)? aLaPermission,
]) {
  final permis = aLaPermission ?? (_) => true;
  return [
    for (final module in modules)
      if (_articlesVisibles(module, aLeDroit, permis) case final articles when articles.isNotEmpty)
        module.avecArticles(articles),
  ];
}

List<ArticleDocumentation> _articlesVisibles(
  ModuleDocumentation module,
  bool Function(String) aLeDroit,
  bool Function(String) aLaPermission,
) => [
  for (final article in module.articles)
    if (article.etapes
            .where(
              (etape) =>
                  (etape.privilege == null || aLeDroit(etape.privilege!)) &&
                  (etape.permission == null || aLaPermission(etape.permission!)),
            )
            .toList()
        case final etapes when etapes.isNotEmpty)
      ArticleDocumentation(
        id: article.id,
        titre: article.titre,
        resume: article.resume,
        etapes: etapes,
      ),
];

// Texte en minuscules et sans accents, pour une recherche tolérante.
String _normaliser(String texte) => texte
    .toLowerCase()
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll(RegExp('[îï]'), 'i')
    .replaceAll(RegExp('[ôö]'), 'o')
    .replaceAll(RegExp('[ùûü]'), 'u')
    .replaceAll('ç', 'c')
    .replaceAll('œ', 'oe')
    .replaceAll('’', "'");

// Vrai si le module, l'un de ses articles ou l'un de leurs points contient le terme cherché.
bool correspondARecherche(ModuleDocumentation module, String recherche) {
  final terme = _normaliser(recherche.trim());
  if (terme.isEmpty) return true;
  bool contient(String texte) => _normaliser(texte).contains(terme);
  if (contient(module.libelle) || contient(module.description)) return true;
  return module.articles.any(
    (article) =>
        contient(article.titre) ||
        contient(article.resume) ||
        article.etapes.any((etape) => contient(etape.titre) || contient(etape.texte)),
  );
}

// Regroupe les modules par catégorie, dans l'ordre du menu, puis selon leur ordre propre.
List<CategorieDocumentation> regrouperParCategorie(List<ModuleDocumentation> modules) {
  final parCategorie = <String, List<ModuleDocumentation>>{};
  for (final module in modules) {
    parCategorie.putIfAbsent(module.categorie, () => []).add(module);
  }
  int rang(String categorie) {
    final index = _ordreCategories.indexOf(categorie);
    return index == -1 ? _ordreCategories.length : index;
  }

  final categories = parCategorie.keys.toList()
    ..sort((a, b) {
      final ecart = rang(a) - rang(b);
      return ecart != 0 ? ecart : a.compareTo(b);
    });
  return [
    for (final categorie in categories)
      (
        categorie: categorie,
        modules: [...parCategorie[categorie]!]..sort((a, b) => a.ordre.compareTo(b.ordre)),
      ),
  ];
}

// Modules qui correspondent à la recherche, rangés par catégorie.
List<CategorieDocumentation> chercherModules(List<ModuleDocumentation> modules, String recherche) {
  final terme = recherche.trim();
  if (terme.isEmpty) return regrouperParCategorie(modules);
  return regrouperParCategorie(modules.where((m) => correspondARecherche(m, terme)).toList());
}

// « 3 modules correspondent à « requête ». », ou null sans recherche ni résultat.
String? resumeRecherche(List<CategorieDocumentation> categories, String recherche) {
  final terme = recherche.trim();
  final nombre = categories.fold<int>(0, (total, categorie) => total + categorie.modules.length);
  if (terme.isEmpty || nombre == 0) return null;
  final verbe = nombre > 1 ? 'modules correspondent' : 'module correspond';
  return '$nombre $verbe à « $terme ».';
}

// Temps de lecture du module, en minutes (au moins une).
int estimerMinutesLecture(ModuleDocumentation module) {
  final textes = [
    module.description,
    for (final article in module.articles) ...[
      article.titre,
      article.resume,
      for (final etape in article.etapes) ...[etape.titre, etape.texte],
    ],
  ];
  final mots = textes.join(' ').split(RegExp(r'\s+')).where((mot) => mot.isNotEmpty).length;
  final minutes = (mots / _motsLusParMinute).round();
  return minutes < 1 ? 1 : minutes;
}

// Découpe un texte de l'aide autour des libellés de l'interface cités entre
// guillemets (« Nouvelle requête ») : ils sont aux index impairs, pour les
// mettre en gras comme sur le site.
List<String> decouperLibelles(String texte) {
  final morceaux = <String>[];
  var debut = 0;
  for (final trouve in RegExp(r'«\s*([^»]+?)\s*»').allMatches(texte)) {
    morceaux
      ..add(texte.substring(debut, trouve.start))
      ..add(trouve.group(1)!);
    debut = trouve.end;
  }
  morceaux.add(texte.substring(debut));
  return morceaux;
}
