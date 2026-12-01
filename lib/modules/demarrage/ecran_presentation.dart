import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/marque_landing.dart';
import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/navigation/routes.dart';
import 'widgets/linky_presentation.dart';
import 'widgets/pied_presentation.dart';

// Présentation en 3 pages, affichée seulement à la première ouverture.
// Sur fond vert très clair : vidéo de Linky en haut, puis le titre, la phrase,
// la progression et les boutons « Suivant » et « Passer ».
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
      animation: 'assets/images/linky/presentation/salue.webp',
      titre: 'Un seul espace\navec ',
      accent: 'CNX 4.0.',
      texte:
          'Clients, fournisseurs et partenaires réunis avec nos équipes, '
          'en toute sécurité.',
    ),
    (
      animation: 'assets/images/linky/presentation/reflechit.webp',
      titre: 'Suivez chaque\n',
      accent: 'affaire.',
      texte:
          "De l'opportunité au projet : avancement, phases et documents "
          'au même endroit.',
    ),
    (
      animation: 'assets/images/linky/presentation/celebre.webp',
      titre: 'Restez en lien\navec ',
      accent: 'nos équipes.',
      texte:
          'Prenez rendez-vous en visio ou sur place, et suivez vos requêtes '
          'jusqu’à leur résolution.',
    ),
  ];

  static const _duree = Duration(milliseconds: 300);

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
      _pages.nextPage(duration: _duree, curve: Curves.easeOut);
    }
  }

  void _revoir() => _pages.animateToPage(0, duration: _duree, curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: CouleursMarque.fondPresentation,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (page) => setState(() => _pageActuelle = page),
                  children: [
                    for (final contenu in _contenus) LinkyPresentation(animation: contenu.animation),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: PiedPresentation(
                  contenu: _contenus[_pageActuelle],
                  page: _pageActuelle,
                  total: _contenus.length,
                  surSuivant: _suivant,
                  surPasser: _terminer,
                  surRevoir: _revoir,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
