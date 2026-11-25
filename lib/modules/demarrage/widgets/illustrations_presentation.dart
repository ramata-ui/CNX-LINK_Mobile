import 'package:flutter/material.dart';

import '../../../composants/marque_landing.dart';

// Illustrations des 3 pages de présentation, posées sur le fond gris clair :
// cartes blanches bordées de gris, le vert seulement pour ce qui est actif.

// Page 1 : la sphère de l'Intelligence Convergente dans un médaillon vert profond.
class IllustrationSphere extends StatelessWidget {
  const IllustrationSphere({super.key, required this.taille});

  final double taille;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: taille,
      height: taille,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: CouleursMarque.vertProfond,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Color(0x1F000000), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: SphereIntelligence(taille: taille * 0.94),
    );
  }
}

// Page 2 : une affaire qui avance dans le pipeline.
class IllustrationAffaires extends StatelessWidget {
  const IllustrationAffaires({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Pastille('Opportunité'),
            _Pastille('Offre'),
            _Pastille('Projet', active: true),
          ],
        ),
        SizedBox(height: 12),
        _CarteAffaire(),
        SizedBox(height: 12),
        _Carte(
          marge: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          enfant: Row(
            children: [
              Icon(Icons.picture_as_pdf_outlined, color: Color(0xFFB53434)),
              SizedBox(width: 10),
              Expanded(child: _TexteFort('compte-rendu.pdf', taille: 14)),
              _TexteGris('Documents', taille: 12),
            ],
          ),
        ),
      ],
    );
  }
}

class _CarteAffaire extends StatelessWidget {
  const _CarteAffaire();

  @override
  Widget build(BuildContext context) {
    return _Carte(
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(child: _TexteFort('Portail fournisseurs', taille: 17)),
              _Pastille('Réalisation', active: true, douce: true),
            ],
          ),
          const SizedBox(height: 4),
          const _TexteGris('NOVALIS · DIGITAL & GO', taille: 12),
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
              color: CouleursMarque.vertCnx,
              backgroundColor: CouleursMarque.trait,
            ),
          ),
        ],
      ),
    );
  }
}

// Page 3 : un rendez-vous confirmé et une requête suivie.
class IllustrationEchanges extends StatelessWidget {
  const IllustrationEchanges({super.key});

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
                  Icon(Icons.videocam_outlined, color: CouleursMarque.ardoise),
                  SizedBox(width: 8),
                  Expanded(child: _TexteFort('Revue de cadrage', taille: 16)),
                  _Pastille('Confirmé', active: true, douce: true),
                ],
              ),
              SizedBox(height: 6),
              _TexteGris('Ven. 20 nov. · 10:00 · Visioconférence CNX-LINK', taille: 13),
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
                  Expanded(child: _TexteFort('R_CNX0004/26', taille: 13)),
                  _Pastille('Approuvé', active: true, douce: true),
                ],
              ),
              SizedBox(height: 4),
              _TexteGris('Demande — CHANGE & GO', taille: 13),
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

// Carte blanche arrondie, fine bordure grise et ombre légère.
class _Carte extends StatelessWidget {
  const _Carte({required this.enfant, this.marge = const EdgeInsets.all(16)});

  final Widget enfant;
  final EdgeInsets marge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: marge,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CouleursMarque.trait),
        boxShadow: const [
          BoxShadow(color: Color(0x0D000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: enfant,
    );
  }
}

// Pastille grise ; verte si active (pleine, ou douce : fond vert pâle).
class _Pastille extends StatelessWidget {
  const _Pastille(this.texte, {this.active = false, this.douce = false});

  final String texte;
  final bool active;
  final bool douce;

  @override
  Widget build(BuildContext context) {
    final (fond, couleur) = switch ((active, douce)) {
      (false, _) => (Colors.white, CouleursMarque.ardoise),
      (true, false) => (CouleursMarque.vertCnx, Colors.white),
      (true, true) => (CouleursMarque.vertPale, CouleursMarque.vertCnx),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(16),
        border: active ? null : Border.all(color: CouleursMarque.bordureChamp),
      ),
      child: Text(texte, style: styleOutfit(taille: 13, graisse: 700, couleur: couleur)),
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
          style: styleOutfit(taille: 11, espacement: 0.5, couleur: CouleursMarque.ardoise),
        ),
        const SizedBox(height: 2),
        _TexteFort(valeur, taille: 14),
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
          color: aGauche ? CouleursMarque.grisBulle : CouleursMarque.vertCnx,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          texte,
          style: styleOutfit(
            taille: 13,
            couleur: aGauche ? CouleursMarque.encre : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _TexteFort extends StatelessWidget {
  const _TexteFort(this.texte, {required this.taille});

  final String texte;
  final double taille;

  @override
  Widget build(BuildContext context) {
    return Text(
      texte,
      style: styleOutfit(taille: taille, graisse: 700, couleur: CouleursMarque.encre),
    );
  }
}

class _TexteGris extends StatelessWidget {
  const _TexteGris(this.texte, {required this.taille});

  final String texte;
  final double taille;

  @override
  Widget build(BuildContext context) {
    return Text(texte, style: styleOutfit(taille: taille, couleur: CouleursMarque.ardoise));
  }
}
