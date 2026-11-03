import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/theme/couleurs.dart';
import 'motif_cnx.dart';

// Présentation en 3 pages (maquettes « Démarrage 1/3 » à « 3/3 »),
// affichée seulement à la première ouverture de l'application.
class EcranPresentation extends ConsumerStatefulWidget {
  const EcranPresentation({super.key});

  @override
  ConsumerState<EcranPresentation> createState() => _EcranPresentationState();
}

class _EcranPresentationState extends ConsumerState<EcranPresentation> {
  final _pages = PageController();
  int _pageActuelle = 0;

  static const _contenus = [
    (
      titre: 'Bienvenue sur CNX Link',
      texte: "Un seul point d'accès pour tous vos échanges avec CNX 4.0, dans un environnement unifié, sécurisé et personnalisé.",
      illustration: _IllustrationBienvenue(),
    ),
    (
      titre: 'Suivez vos affaires',
      texte: "De l'opportunité au projet, voyez où en est chaque affaire et retrouvez tous ses documents.",
      illustration: _IllustrationAffaires(),
    ),
    (
      titre: 'Échangez avec CNX 4.0',
      texte: 'Prenez rendez-vous en visio ou en présentiel, et suivez vos requêtes jusqu’à leur résolution.',
      illustration: _IllustrationEchanges(),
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

    return Scaffold(
      backgroundColor: CouleursCnx.primaireFonce,
      body: Stack(
        // Le contenu occupe tout l'écran, sinon il se cale en haut à gauche.
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: MotifCnx()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 128,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                        child: Image.asset('assets/images/logo_horizontal.png'),
                      ),
                      const Spacer(),
                      if (!derniere)
                        TextButton(
                          onPressed: _terminer,
                          style: TextButton.styleFrom(foregroundColor: Colors.white),
                          child: const Text('Passer', style: TextStyle(fontWeight: FontWeight.w600)),
                        ),
                    ],
                  ),
                  Expanded(
                    child: PageView(
                      controller: _pages,
                      onPageChanged: (page) => setState(() => _pageActuelle = page),
                      children: [
                        for (final contenu in _contenus) Center(child: SingleChildScrollView(child: contenu.illustration)),
                      ],
                    ),
                  ),
                  Text(
                    _contenus[_pageActuelle].titre,
                    style: const TextStyle(color: Colors.white, fontSize: 28, height: 1.2, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _contenus[_pageActuelle].texte,
                    style: const TextStyle(color: Color(0xFFE2F0E9), fontSize: 15, height: 1.45),
                  ),
                  const SizedBox(height: 16),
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
                              color: i == _pageActuelle ? Colors.white : const Color(0xFF6F9E8B),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: _suivant,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: CouleursCnx.primaireFonce,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      child: Text(derniere ? 'Commencer' : 'Suivant'),
                    ),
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

// Carte blanche arrondie utilisée dans les illustrations.
class _Carte extends StatelessWidget {
  const _Carte({required this.enfant, this.marge = const EdgeInsets.all(16)});

  final Widget enfant;
  final EdgeInsets marge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: marge,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: enfant,
    );
  }
}

class _Pastille extends StatelessWidget {
  const _Pastille(this.texte, {this.fond = Colors.white, this.couleur = CouleursCnx.primaireFonce});

  final String texte;
  final Color fond;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(16)),
      child: Text(texte, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: couleur)),
    );
  }
}

// Page 1 : les publics et les quatre grands modules.
class _IllustrationBienvenue extends StatelessWidget {
  const _IllustrationBienvenue();

  @override
  Widget build(BuildContext context) {
    const modules = [
      (icone: Icons.work_outline_rounded, libelle: 'Pipeline'),
      (icone: Icons.calendar_today_outlined, libelle: 'Rendez-vous'),
      (icone: Icons.support_agent_rounded, libelle: 'Requêtes'),
      (icone: Icons.description_outlined, libelle: 'Documents'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Wrap(spacing: 8, runSpacing: 8, children: [
          _Pastille('Clients'),
          _Pastille('Fournisseurs'),
          _Pastille('Partenaires'),
        ]),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.25,
          children: [
            for (final module in modules)
              _Carte(
                enfant: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(module.icone, size: 28, color: CouleursCnx.primaire),
                    Text(module.libelle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
          ],
        ),
      ],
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
        const Wrap(spacing: 8, runSpacing: 8, children: [
          _Pastille('Opportunité', fond: Color(0x33FFFFFF), couleur: Colors.white),
          _Pastille('Offre', fond: Color(0x33FFFFFF), couleur: Colors.white),
          _Pastille('Projet'),
        ]),
        const SizedBox(height: 12),
        _Carte(
          enfant: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Portail fournisseurs', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  ),
                  _Pastille('Réalisation', fond: CouleursCnx.primaireClair, couleur: CouleursCnx.primaire),
                ],
              ),
              const SizedBox(height: 4),
              const Text('NOVALIS · DIGITAL & GO', style: TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire)),
              const SizedBox(height: 14),
              const Row(
                children: [
                  Expanded(child: _Info(libelle: 'PRIORITÉ', valeur: 'Modérée')),
                  Expanded(child: _Info(libelle: 'MONTANT', valeur: '150 K FCFA')),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: const LinearProgressIndicator(
                  value: 0.45,
                  minHeight: 6,
                  color: CouleursCnx.primaire,
                  backgroundColor: CouleursCnx.bordure,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Carte(
          marge: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          enfant: Row(
            children: const [
              Icon(Icons.picture_as_pdf_outlined, color: Color(0xFFB53434)),
              SizedBox(width: 10),
              Expanded(child: Text('compte-rendu.pdf', style: TextStyle(fontWeight: FontWeight.w600))),
              Text('Documents', style: TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire)),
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
        Text(libelle, style: const TextStyle(fontSize: 11, letterSpacing: 0.5, color: CouleursCnx.texteSecondaire)),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Carte(
          enfant: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.videocam_outlined, color: CouleursCnx.primaire),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Revue de cadrage', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                  _Pastille('Confirmé', fond: CouleursCnx.primaireClair, couleur: CouleursCnx.primaire),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Ven. 20 nov. · 10:00 · Visioconférence CNX-LINK',
                style: TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Carte(
          enfant: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('R_CNX0004/26', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                  _Pastille('Approuvé', fond: CouleursCnx.primaireClair, couleur: CouleursCnx.primaire),
                ],
              ),
              const SizedBox(height: 4),
              const Text('Demande — CHANGE & GO', style: TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire)),
              const SizedBox(height: 12),
              const _Bulle('Bonjour, votre demande a bien été prise en charge.', aGauche: true),
              const SizedBox(height: 8),
              const _Bulle('Merci pour votre retour.', aGauche: false),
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
          color: aGauche ? CouleursCnx.fondBoutonRond : CouleursCnx.primaire,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(texte, style: TextStyle(fontSize: 13, color: aGauche ? CouleursCnx.texte : Colors.white)),
      ),
    );
  }
}
