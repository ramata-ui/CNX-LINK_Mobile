import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/marque_landing.dart';
import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/navigation/routes.dart';

// Présentation en 3 pages, affichée seulement à la première ouverture, aux
// couleurs de la nouvelle landing CNX 4.0 : fond vert profond et ses vagues,
// logo CNX 4.0 clair, « Passer » en contour clair, bouton blanc.
// Page 1 : le Hero de la landing (sphère de l'Intelligence Convergente).
// Pages 2 et 3 : ce que l'on fait dans CNX Link.
class EcranPresentation extends ConsumerStatefulWidget {
  const EcranPresentation({super.key});

  @override
  ConsumerState<EcranPresentation> createState() => _EcranPresentationState();
}

typedef _Contenu = ({String surTitre, String titre, String accent, String texte});

class _EcranPresentationState extends ConsumerState<EcranPresentation> {
  final _pages = PageController();
  int _pageActuelle = 0;

  // Titre suivi de sa partie en vert vif, comme « avantage local » sur la landing.
  static const List<_Contenu> _contenus = [
    (
      surTitre: 'Bienvenue sur CNX Link',
      titre: 'Quand une expertise de classe mondiale devient un ',
      accent: 'avantage local',
      texte:
          "CNX 4.0 est une entreprise d'ingénierie des capacités. CNX Link réunit clients, fournisseurs et "
          'partenaires avec ses équipes, dans un environnement unifié, sécurisé et personnalisé.',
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
          'Prenez rendez-vous en visio ou en présentiel, et suivez vos requêtes jusqu’à leur résolution.',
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

  Widget _illustration(int page, BoxConstraints contraintes) {
    return switch (page) {
      0 => SphereIntelligence(
        taille: (contraintes.maxWidth * 0.9)
            .clamp(0, contraintes.maxHeight - 24)
            .clamp(0, 420)
            .toDouble(),
      ),
      1 => const _IllustrationAffaires(),
      _ => const _IllustrationEchanges(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final derniere = _pageActuelle == _contenus.length - 1;
    final contenu = _contenus[_pageActuelle];

    return Scaffold(
      backgroundColor: CouleursMarque.vertProfond,
      body: FondMarque(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Image.asset(
                      'assets/images/logo_cnx_4_0_clair.png',
                      height: 40,
                      semanticLabel: 'CNX 4.0',
                    ),
                    const Spacer(),
                    if (!derniere)
                      BoutonMarque(
                        libelle: 'Passer',
                        genre: GenreBoutonMarque.contourClair,
                        petit: true,
                        surAppui: _terminer,
                      ),
                  ],
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: _contenus.length,
                    onPageChanged: (page) => setState(() => _pageActuelle = page),
                    itemBuilder: (context, page) => LayoutBuilder(
                      builder: (context, contraintes) => Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: _illustration(page, contraintes),
                        ),
                      ),
                    ),
                  ),
                ),
                Text(
                  contenu.surTitre,
                  style: styleOutfit(graisse: 700, couleur: const Color(0xC7FFFFFF)),
                ),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: contenu.titre),
                      TextSpan(
                        text: contenu.accent,
                        style: const TextStyle(color: CouleursMarque.vertVif),
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                  style: styleOutfit(
                    taille: 28,
                    graisse: 700,
                    couleur: Colors.white,
                    hauteur: 1.12,
                    espacement: -0.5,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  contenu.texte,
                  style: styleOutfit(graisse: 300, couleur: const Color(0xCCFFFFFF), hauteur: 1.6),
                ),
                const SizedBox(height: 18),
                Semantics(
                  label: 'Étape ${_pageActuelle + 1} sur ${_contenus.length}',
                  child: Row(
                    children: [
                      for (var i = 0; i < _contenus.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 6),
                          width: i == _pageActuelle ? 24 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i == _pageActuelle
                                ? CouleursMarque.vertVif
                                : const Color(0x59FFFFFF),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                BoutonMarque(
                  libelle: derniere ? 'Commencer' : 'Suivant',
                  genre: GenreBoutonMarque.blanc,
                  surAppui: _suivant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Carte blanche arrondie utilisée dans les illustrations.
class _Carte extends StatelessWidget {
  const _Carte({required this.enfant, this.marge = const EdgeInsets.all(16)});

  final Widget enfant;
  final EdgeInsets marge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: marge,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: enfant,
    );
  }
}

class _Pastille extends StatelessWidget {
  const _Pastille(
    this.texte, {
    this.fond = Colors.white,
    this.couleur = CouleursMarque.vertProfond,
  });

  final String texte;
  final Color fond;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(16)),
      child: Text(
        texte,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: couleur),
      ),
    );
  }
}

// Page 2 : une affaire qui avance dans le pipeline.
class _IllustrationAffaires extends StatelessWidget {
  const _IllustrationAffaires();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Pastille('Opportunité', fond: Color(0x33FFFFFF), couleur: Colors.white),
            _Pastille('Offre', fond: Color(0x33FFFFFF), couleur: Colors.white),
            _Pastille('Projet'),
          ],
        ),
        const SizedBox(height: 12),
        _Carte(
          enfant: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'Portail fournisseurs',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ),
                  _Pastille(
                    'Réalisation',
                    fond: CouleursMarque.vertPale,
                    couleur: CouleursMarque.vertCnx,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'NOVALIS · DIGITAL & GO',
                style: TextStyle(fontSize: 12, color: CouleursMarque.ardoise),
              ),
              const SizedBox(height: 14),
              const Row(
                children: [
                  Expanded(
                    child: _Info(libelle: 'PRIORITÉ', valeur: 'Modérée'),
                  ),
                  Expanded(
                    child: _Info(libelle: 'MONTANT', valeur: '150 K FCFA'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: const LinearProgressIndicator(
                  value: 0.45,
                  minHeight: 6,
                  color: CouleursMarque.vertCnx,
                  backgroundColor: CouleursMarque.trait,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _Carte(
          marge: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          enfant: Row(
            children: [
              Icon(Icons.picture_as_pdf_outlined, color: Color(0xFFB53434)),
              SizedBox(width: 10),
              Expanded(
                child: Text('compte-rendu.pdf', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
              Text('Documents', style: TextStyle(fontSize: 12, color: CouleursMarque.ardoise)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.libelle, required this.valeur});

  final String libelle;
  final String valeur;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          libelle,
          style: const TextStyle(fontSize: 11, letterSpacing: 0.5, color: CouleursMarque.ardoise),
        ),
        const SizedBox(height: 2),
        Text(valeur, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

// Page 3 : un rendez-vous confirmé et une requête suivie.
class _IllustrationEchanges extends StatelessWidget {
  const _IllustrationEchanges();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Carte(
          enfant: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.videocam_outlined, color: CouleursMarque.vertCnx),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Revue de cadrage',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                  _Pastille(
                    'Confirmé',
                    fond: CouleursMarque.vertPale,
                    couleur: CouleursMarque.vertCnx,
                  ),
                ],
              ),
              SizedBox(height: 6),
              Text(
                'Ven. 20 nov. · 10:00 · Visioconférence CNX-LINK',
                style: TextStyle(fontSize: 13, color: CouleursMarque.ardoise),
              ),
            ],
          ),
        ),
        SizedBox(height: 12),
        _Carte(
          enfant: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'R_CNX0004/26',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                  _Pastille(
                    'Approuvé',
                    fond: CouleursMarque.vertPale,
                    couleur: CouleursMarque.vertCnx,
                  ),
                ],
              ),
              SizedBox(height: 4),
              Text(
                'Demande — CHANGE & GO',
                style: TextStyle(fontSize: 13, color: CouleursMarque.ardoise),
              ),
              SizedBox(height: 12),
              _Bulle('Bonjour, votre demande a bien été prise en charge.', aGauche: true),
              SizedBox(height: 8),
              _Bulle('Merci pour votre retour.', aGauche: false),
            ],
          ),
        ),
      ],
    );
  }
}

class _Bulle extends StatelessWidget {
  const _Bulle(this.texte, {required this.aGauche});

  final String texte;
  final bool aGauche;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: aGauche ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 230),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: aGauche ? CouleursMarque.vertPale : CouleursMarque.vertCnx,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          texte,
          style: TextStyle(fontSize: 13, color: aGauche ? CouleursMarque.encre : Colors.white),
        ),
      ),
    );
  }
}
