import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/linky.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'contenu_documentation.dart';
import 'regles_documentation.dart';

// Modules du centre d'aide réduits aux points que l'utilisateur connecté voit
// dans l'application, comme useModulesDocumentation sur le site web.
final modulesDocumentationProvider = Provider<List<ModuleDocumentation>>((ref) {
  final utilisateur = ref.watch(utilisateurConnecteProvider).value;
  if (utilisateur == null) return const [];
  return filtrerParDroits(modulesDocumentation, utilisateur.peut, utilisateur.aLaPermission);
});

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
    final recherche = _recherche.text.trim();
    final categories = regrouperParCategorie(
      recherche.isEmpty ? modules : modules.where((module) => correspondARecherche(module, recherche)).toList(),
    );
    final nombreResultats = categories.fold<int>(0, (total, categorie) => total + categorie.modules.length);

    return Scaffold(
      backgroundColor: CouleursCnx.fondEcran,
      body: Column(
        children: [
          const Entete(titre: 'Documentation', avecRetour: true),
          Expanded(
            child: chargement
                ? const AffichageChargement()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      _Accueil(
                        champ: TextField(
                          controller: _recherche,
                          onChanged: (_) => setState(() {}),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Rechercher un module, un geste, un écran…',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _recherche.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Effacer',
                                    icon: const Icon(Icons.close_rounded),
                                    onPressed: () => setState(_recherche.clear),
                                  ),
                          ),
                        ),
                        resultat: recherche.isEmpty || nombreResultats == 0
                            ? null
                            : '$nombreResultats ${nombreResultats > 1 ? 'modules correspondent' : 'module correspond'} à « $recherche ».',
                      ),
                      if (categories.isEmpty)
                        SizedBox(
                          height: 300,
                          child: AffichageVide(
                            linky: recherche.isEmpty ? null : ExpressionLinky.reflechit,
                            icone: Icons.menu_book_outlined,
                            titre: recherche.isEmpty ? 'Aucun article' : 'Aucun résultat',
                            texte: recherche.isEmpty
                                ? "Aucun module de l'aide n'est ouvert à votre rôle."
                                : "Aucun résultat pour « $recherche ». Essayez un autre mot, ou le nom d'un bouton de l'écran.",
                          ),
                        ),
                      for (final categorie in categories) ...[
                        const SizedBox(height: 26),
                        Text(
                          categorie.categorie.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.9,
                            color: Color(0xFF9AA3AF),
                          ),
                        ),
                        for (final module in categorie.modules) ...[
                          const SizedBox(height: 12),
                          _CarteModule(
                            module: module,
                            surAppui: () => context.push(Routes.versModuleDocumentation(module.id)),
                          ),
                        ],
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// Bloc d'accueil vert pâle, avec la recherche.
class _Accueil extends StatelessWidget {
  const _Accueil({required this.champ, this.resultat});

  final Widget champ;
  final String? resultat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE1EEE7)),
        gradient: const RadialGradient(
          center: Alignment.topLeft,
          radius: 1.6,
          colors: [Color(0xFFE7F5ED), Color(0xFFF5FBF8), Colors.white],
          stops: [0, 0.42, 1],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Comment pouvons-nous vous aider ?',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: CouleursCnx.texte),
          ),
          const SizedBox(height: 8),
          const Text(
            'Des articles pas à pas pour chaque module de CNX LINK.',
            style: TextStyle(fontSize: 14, height: 1.55, color: Color(0xFF4B5563)),
          ),
          const SizedBox(height: 14),
          champ,
          if (resultat case final texte?) ...[
            const SizedBox(height: 8),
            Text(texte, style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire)),
          ],
        ],
      ),
    );
  }
}

// Carte d'un module : icône, nom, description et nombre d'articles.
class _CarteModule extends StatelessWidget {
  const _CarteModule({required this.module, required this.surAppui});

  final ModuleDocumentation module;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    final nombre = module.articles.length;
    return Material(
      color: CouleursCnx.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE8EAED)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: surAppui,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconeModule(icone: module.icone),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      module.libelle,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: CouleursCnx.texte),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Color(0xFF9AA3AF)),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                module.description,
                style: const TextStyle(fontSize: 12.5, height: 1.5, color: CouleursCnx.texteSecondaire),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFFF4F6F5), borderRadius: BorderRadius.circular(999)),
                child: Text(
                  '$nombre ${nombre > 1 ? 'articles' : 'article'}',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF354155)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Icône d'un module dans son carré vert pâle.
class IconeModule extends StatelessWidget {
  const IconeModule({super.key, required this.icone, this.taille = 36});

  final IconData icone;
  final double taille;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(color: const Color(0xFFF2F8F5), borderRadius: BorderRadius.circular(taille * 0.28)),
      child: Icon(icone, size: taille * 0.5, color: CouleursCnx.primaireVif),
    );
  }
}
