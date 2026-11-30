import 'package:flutter/material.dart';

import '../../../composants/marque_landing.dart';

// Illustrations des 3 pages de présentation, posées dans le panneau gris clair :
// une ou deux petites cartes blanches, le vert seulement pour ce qui est actif.

// Page 1 : le symbole CNX et les trois publics de CNX Link.
class IllustrationBienvenue extends StatelessWidget {
  const IllustrationBienvenue({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LogoRond(),
        SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [_Etiquette('Clients'), _Etiquette('Fournisseurs'), _Etiquette('Partenaires')],
        ),
      ],
    );
  }
}

// Page 2 : un projet qui avance et un de ses documents.
class IllustrationProjets extends StatelessWidget {
  const IllustrationProjets({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Carte(
          enfants: [
            const _Ligne(titre: 'Portail fournisseurs', droite: _Pastille('Réalisation')),
            const _TexteGris('Phase Développement · Sprint 2'),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: const LinearProgressIndicator(
                value: 0.45,
                minHeight: 5,
                color: CouleursMarque.vertCnx,
                backgroundColor: CouleursMarque.trait,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const _Carte(
          enfants: [_Ligne(titre: 'compte-rendu.pdf', droite: _TexteGris('Documents'))],
        ),
      ],
    );
  }
}

// Page 3 : un rendez-vous confirmé et un échange sur une requête.
class IllustrationEchanges extends StatelessWidget {
  const IllustrationEchanges({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Carte(
          enfants: [
            _Ligne(titre: 'Revue de cadrage', droite: _Pastille('Confirmé')),
            _TexteGris('Jeu. 26 nov. · 10:00 · Visio CNX-LINK'),
          ],
        ),
        SizedBox(height: 10),
        _Carte(
          enfants: [
            _Bulle('Votre demande est prise en charge.', aGauche: true),
            _Bulle('Merci !', aGauche: false),
          ],
        ),
      ],
    );
  }
}

// Petite carte blanche bordée de gris, contenu espacé de 6.
class _Carte extends StatelessWidget {
  const _Carte({required this.enfants});

  final List<Widget> enfants;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CouleursMarque.trait),
        boxShadow: const [
          BoxShadow(color: Color(0x0D000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6, children: enfants),
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({required this.titre, required this.droite});

  final String titre;
  final Widget droite;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            titre,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: styleOutfit(taille: 14, graisse: 600, couleur: CouleursMarque.encre),
          ),
        ),
        const SizedBox(width: 8),
        droite,
      ],
    );
  }
}

class _Pastille extends StatelessWidget {
  const _Pastille(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: CouleursMarque.vertPale,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        texte,
        style: styleOutfit(taille: 11, graisse: 600, couleur: CouleursMarque.vertCnx),
      ),
    );
  }
}

class _Etiquette extends StatelessWidget {
  const _Etiquette(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CouleursMarque.bordureChamp),
      ),
      child: Text(
        texte,
        style: styleOutfit(taille: 12, graisse: 500, couleur: CouleursMarque.ardoise),
      ),
    );
  }
}

class _TexteGris extends StatelessWidget {
  const _TexteGris(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Text(texte, style: styleOutfit(taille: 12, couleur: CouleursMarque.ardoise));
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
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: aGauche ? CouleursMarque.grisBulle : CouleursMarque.vertCnx,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          texte,
          style: styleOutfit(taille: 12, couleur: aGauche ? CouleursMarque.encre : Colors.white),
        ),
      ),
    );
  }
}
