import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/barre_bas.dart';
import '../../composants/menu_lateral.dart';
import '../../modules/documents/etat_dossier_documents.dart';
import 'routes.dart';

// Clé du cadre des onglets : la visite guidée ouvre et ferme le menu ☰ avec elle.
final cleCoquille = GlobalKey<ScaffoldState>();

// Cadre commun aux cinq onglets : menu ☰ à gauche et barre du bas.
// La page de l'onglet s'affiche au milieu et place elle-même son en-tête.
// Dans un dossier de Documents, la barre du bas disparaît.
class CoquillePrincipale extends ConsumerWidget {
  const CoquillePrincipale({super.key, required this.cheminActuel, required this.enfant});

  final String cheminActuel;
  final Widget enfant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dansDossier =
        cheminActuel == Routes.documents && ref.watch(dossierDocumentsOuvertProvider);
    return Scaffold(
      key: cleCoquille,
      drawer: const MenuLateral(),
      drawerScrimColor: const Color(0x99111928),
      body: enfant,
      bottomNavigationBar: dansDossier ? null : BarreBas(cheminActuel: cheminActuel),
    );
  }
}

// Les cinq onglets côte à côte, comme sur WhatsApp : la page suit le doigt et
// l'onglet voisin entre par le côté. Un appui sur la barre du bas fait glisser
// jusqu'à l'onglet choisi. Une rangée qui défile sur le côté (pastilles,
// onglets) garde son propre glissement quand il commence sur elle.
// Dans un dossier de Documents, le glissement entre onglets est coupé.
class PagesOnglets extends ConsumerStatefulWidget {
  const PagesOnglets({super.key, required this.coquille, required this.onglets});

  final StatefulNavigationShell coquille;
  final List<Widget> onglets;

  @override
  ConsumerState<PagesOnglets> createState() => _PagesOngletsState();
}

class _PagesOngletsState extends ConsumerState<PagesOnglets> {
  late final _pages = PageController(initialPage: widget.coquille.currentIndex);

  @override
  void didUpdateWidget(PagesOnglets ancien) {
    super.didUpdateWidget(ancien);
    final index = widget.coquille.currentIndex;
    if (!_pages.hasClients || (_pages.page ?? index.toDouble()).round() == index) return;
    // Onglet voisin : on glisse jusqu'à lui ; plus loin, on y saute sans traverser les autres.
    if ((_pages.page!.round() - index).abs() == 1) {
      _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _pages.jumpToPage(index);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dansDossier = ref.watch(dossierDocumentsOuvertProvider);
    return PageView(
      controller: _pages,
      physics: dansDossier ? const NeverScrollableScrollPhysics() : null,
      onPageChanged: (index) {
        if (index != widget.coquille.currentIndex) widget.coquille.goBranch(index);
      },
      children: [for (final onglet in widget.onglets) _GardeEnVie(child: onglet)],
    );
  }
}

// Garde un onglet en mémoire quand il sort de l'écran : il retrouve son
// défilement et ses filtres quand on y revient.
class _GardeEnVie extends StatefulWidget {
  const _GardeEnVie({required this.child});

  final Widget child;

  @override
  State<_GardeEnVie> createState() => _GardeEnVieState();
}

class _GardeEnVieState extends State<_GardeEnVie> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
