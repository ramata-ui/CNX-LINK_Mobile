import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/marque_landing.dart';
import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/navigation/routes.dart';
import 'widgets/illustrations_presentation.dart';
import 'widgets/pied_presentation.dart';

// Présentation en 3 pages, affichée seulement à la première ouverture.
// En haut le logo CNX Link et « Passer », au milieu une petite illustration dans
// un panneau gris clair, en bas les textes centrés, la progression et le bouton.
class EcranPresentation extends ConsumerStatefulWidget {
  const EcranPresentation({super.key});

  @override
  ConsumerState<EcranPresentation> createState() => _EcranPresentationState();
}

class _EcranPresentationState extends ConsumerState<EcranPresentation> {
  final _pages = PageController();
  int _pageActuelle = 0;

  static const List<ContenuPresentation> _contenus = [
    (
      surTitre: 'Bienvenue',
      titre: 'Un seul espace avec ',
      accent: 'CNX 4.0',
      texte:
          'Clients, fournisseurs et partenaires réunis avec nos équipes, '
          'en toute sécurité.',
    ),
    (
      surTitre: 'Vos projets',
      titre: 'Suivez chaque ',
      accent: 'affaire',
      texte:
          "De l'opportunité au projet : avancement, phases et documents "
          'au même endroit.',
    ),
    (
      surTitre: 'Vos échanges',
      titre: 'Restez en lien avec ',
      accent: 'nos équipes',
      texte:
          'Prenez rendez-vous en visio ou sur place, et suivez vos requêtes '
          'jusqu’à leur résolution.',
    ),
  ];

  static const _illustrations = [
    IllustrationBienvenue(),
    IllustrationProjets(),
    IllustrationEchanges(),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _terminer() async {
    await ref.read(preferencesLocalesProvider).marquerPresentationVue();
    if (mounted) context.go(Routes.connexion);
  }

  void _suivant() {
    if (_pageActuelle == _contenus.length - 1) {
      _terminer();
    } else {
      _pages.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BarreHaut(montrerPasser: _pageActuelle < _contenus.length - 1, surPasser: _terminer),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (page) => setState(() => _pageActuelle = page),
                  children: [for (final illustration in _illustrations) _Panneau(illustration)],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
                child: PiedPresentation(
                  contenu: _contenus[_pageActuelle],
                  page: _pageActuelle,
                  total: _contenus.length,
                  surSuivant: _suivant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Logo CNX Link à gauche, « Passer » en gris à droite ; hauteur fixe pour que
// le logo ne bouge pas quand « Passer » disparaît.
class _BarreHaut extends StatelessWidget {
  const _BarreHaut({required this.montrerPasser, required this.surPasser});

  final bool montrerPasser;
  final VoidCallback surPasser;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            Image.asset(
              'assets/images/logo_cnx_link_v3.png',
              height: 26,
              semanticLabel: 'CNX Link',
            ),
            const Spacer(),
            if (montrerPasser)
              TextButton(
                onPressed: surPasser,
                style: TextButton.styleFrom(foregroundColor: CouleursMarque.ardoise),
                child: Text('Passer', style: styleOutfit(graisse: 500)),
              ),
          ],
        ),
      ),
    );
  }
}

// Panneau gris clair arrondi qui porte l'illustration, centrée.
class _Panneau extends StatelessWidget {
  const _Panneau(this.illustration);

  final Widget illustration;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: CouleursMarque.grisFond,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: illustration,
            ),
          ),
        ),
      ),
    );
  }
}
