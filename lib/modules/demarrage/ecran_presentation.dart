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
// Haut gris clair (logo CNX Link, « Passer », illustration), bas blanc (textes,
// progression, bouton). Le vert sert aux accents : mot clé, point actif, bouton.
// Page 1 : la sphère de l'Intelligence Convergente. Pages 2 et 3 : CNX Link au quotidien.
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
      surTitre: 'Bienvenue sur CNX Link',
      titre: 'Quand une expertise de classe mondiale devient un ',
      accent: 'avantage local',
      texte:
          "CNX 4.0 est une entreprise d'ingénierie des capacités. CNX Link réunit clients, "
          'fournisseurs et partenaires avec ses équipes, dans un environnement unifié, '
          'sécurisé et personnalisé.',
    ),
    (
      surTitre: 'Vos affaires',
      titre: "De l'opportunité au projet, suivez chaque ",
      accent: 'affaire',
      texte: 'Voyez où en est chaque affaire et retrouvez tous ses documents au même endroit.',
    ),
    (
      surTitre: 'Vos échanges',
      titre: 'Échangez avec les équipes ',
      accent: 'CNX 4.0',
      texte:
          'Prenez rendez-vous en visio ou en présentiel, et suivez vos requêtes '
          'jusqu’à leur résolution.',
    ),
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
    final derniere = _pageActuelle == _contenus.length - 1;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _PanneauGris(
                pages: _pages,
                montrerPasser: !derniere,
                surPasser: _terminer,
                surChangement: (page) => setState(() => _pageActuelle = page),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
                child: PiedPresentation(
                  contenu: _contenus[_pageActuelle],
                  page: _pageActuelle,
                  total: _contenus.length,
                  surSuivant: _suivant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Haut de l'écran : fond gris clair arrondi en bas, logo, « Passer » et illustrations.
class _PanneauGris extends StatelessWidget {
  const _PanneauGris({
    required this.pages,
    required this.montrerPasser,
    required this.surPasser,
    required this.surChangement,
  });

  final PageController pages;
  final bool montrerPasser;
  final VoidCallback surPasser;
  final ValueChanged<int> surChangement;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: CouleursMarque.grisFond,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
              // Hauteur fixe : le logo ne bouge pas quand « Passer » disparaît.
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/logo_cnx_link_v3.png',
                      height: 30,
                      semanticLabel: 'CNX Link',
                    ),
                    const Spacer(),
                    if (montrerPasser)
                      TextButton(
                        onPressed: surPasser,
                        style: TextButton.styleFrom(foregroundColor: CouleursMarque.ardoise),
                        child: Text('Passer', style: styleOutfit(graisse: 600)),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: pages,
                onPageChanged: surChangement,
                children: const [
                  _PageIllustration(sphere: true),
                  _PageIllustration(enfant: IllustrationAffaires()),
                  _PageIllustration(enfant: IllustrationEchanges()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Illustration centrée ; la sphère prend la place disponible.
class _PageIllustration extends StatelessWidget {
  const _PageIllustration({this.enfant, this.sphere = false});

  final Widget? enfant;
  final bool sphere;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        final taille = (contraintes.maxWidth * 0.78)
            .clamp(0.0, contraintes.maxHeight - 32)
            .clamp(0.0, 360.0);
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: sphere ? IllustrationSphere(taille: taille) : enfant,
          ),
        );
      },
    );
  }
}
