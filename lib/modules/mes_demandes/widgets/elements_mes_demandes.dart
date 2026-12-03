import 'package:flutter/material.dart';

import '../../../noyau/theme/couleurs.dart';
import '../modeles_mes_demandes.dart';
import '../regles_mes_demandes.dart';

// Éléments communs de Mes demandes (maquettes « 35 » à « 39 ») : fond blanc,
// vert CNX pour les actions et ce qui est engagé, gris doux pour le reste.

abstract final class CouleursDemandes {
  static const vertClair = Color(0xFFEEF6F1);
  static const gris = Color(0xFFF4F6F5);
  static const bordure = Color(0xFFE8ECEF);
  static const secondaire = Color(0xFF5B647B);
  static const titreSection = Color(0xFF8D97A5);

  // Voile vert-gris en haut de l'écran, qui passe au blanc.
  static const halo = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFEEF5F1), Colors.white],
    stops: [0, 0.32],
  );
}

const styleTitreSectionDemandes = TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w600,
  letterSpacing: 0.8,
  color: CouleursDemandes.titreSection,
);

// Bouton carré blanc à bordure grise (retour, fermer).
class BoutonCarreDemandes extends StatelessWidget {
  const BoutonCarreDemandes({
    super.key,
    required this.icone,
    required this.libelle,
    required this.surAppui,
  });

  final IconData icone;
  final String libelle;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: libelle,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: CouleursDemandes.bordure),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: surAppui,
          child: SizedBox.square(
            dimension: 44,
            child: Icon(icone, size: 20, color: CouleursCnx.texte),
          ),
        ),
      ),
    );
  }
}

// Onglets en pilule : l'actif en vert, les autres en gris sur un rail gris.
class OngletsDemandes extends StatelessWidget {
  const OngletsDemandes({
    super.key,
    required this.libelles,
    required this.actif,
    required this.surChoix,
  });

  final List<String> libelles;
  final int actif;
  final ValueChanged<int> surChoix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: CouleursDemandes.gris,
        borderRadius: BorderRadius.circular(23),
      ),
      child: Row(
        children: [
          for (final (index, libelle) in libelles.indexed)
            Expanded(
              child: GestureDetector(
                onTap: () => surChoix(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: index == actif ? CouleursCnx.primaire : Colors.transparent,
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: Text(
                    libelle,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: index == actif ? FontWeight.w600 : FontWeight.w500,
                      color: index == actif ? Colors.white : CouleursDemandes.secondaire,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Petite pastille de statut.
class PastilleDemande extends StatelessWidget {
  const PastilleDemande(this.libelle, {super.key, this.ton = TonPastille.neutre});

  final String libelle;
  final TonPastille ton;

  @override
  Widget build(BuildContext context) {
    final (fond, texte) = switch (ton) {
      TonPastille.vert => (CouleursDemandes.vertClair, CouleursCnx.primaire),
      TonPastille.vertPlein => (CouleursCnx.primaire, Colors.white),
      TonPastille.alerte => (const Color(0xFFFEF0E6), CouleursCnx.avertissement),
      TonPastille.neutre => (CouleursDemandes.gris, const Color(0xFF4B5563)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(10)),
      child: Text(
        libelle,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: texte),
      ),
    );
  }
}

enum TonPastille { vert, vertPlein, alerte, neutre }

// Icône du domaine dans un carré blanc : l'image envoyée, sinon l'icône de la palette.
class IconeDomaine extends StatelessWidget {
  const IconeDomaine({super.key, required this.domaine, this.taille = 30, this.couleur});

  final DomaineCapacite domaine;
  final double taille;
  final Color? couleur;

  @override
  Widget build(BuildContext context) {
    final teinte = couleur ?? CouleursCnx.primaire;
    final icone = Icon(iconeDomaine(domaine.icone), size: taille * 0.56, color: teinte);
    return Container(
      width: taille,
      height: taille,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(taille * 0.3),
      ),
      child: domaine.urlImageIcone == null
          ? icone
          : Image.network(
              domaine.urlImageIcone!,
              width: taille * 0.56,
              height: taille * 0.56,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => icone,
            ),
    );
  }
}

// Bouton d'action compact d'une ligne : plein vert, ou bordé gris à texte vert.
class BoutonLigneDemandes extends StatelessWidget {
  const BoutonLigneDemandes({
    super.key,
    required this.libelle,
    required this.surAppui,
    this.plein = false,
  });

  final String libelle;
  final VoidCallback? surAppui;
  final bool plein;

  @override
  Widget build(BuildContext context) {
    const forme = StadiumBorder();
    const texte = TextStyle(fontSize: 13, fontWeight: FontWeight.w600);
    const taille = Size(0, 34);
    const marges = EdgeInsets.symmetric(horizontal: 12);
    return plein
        ? FilledButton(
            onPressed: surAppui,
            style: FilledButton.styleFrom(
              backgroundColor: CouleursCnx.primaire,
              minimumSize: taille,
              padding: marges,
              shape: forme,
              textStyle: texte,
            ),
            child: Text(libelle),
          )
        : OutlinedButton(
            onPressed: surAppui,
            style: OutlinedButton.styleFrom(
              foregroundColor: CouleursCnx.primaire,
              minimumSize: taille,
              padding: marges,
              shape: forme,
              side: const BorderSide(color: CouleursDemandes.bordure),
              textStyle: texte,
            ),
            child: Text(libelle),
          );
  }
}
